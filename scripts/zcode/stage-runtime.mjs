import { chmod, cp, mkdir, readFile, writeFile } from 'node:fs/promises';
import { dirname, resolve } from 'node:path';
import { pathToFileURL } from 'node:url';

const [source, output, arch] = process.argv.slice(2);
if (!source || !output || !['x64', 'arm64'].includes(arch)) {
  throw new Error('Usage: node stage-runtime.mjs SOURCE OUTPUT x64|arm64');
}
const root = resolve(source);
const destination = resolve(output);
const cliRoot = resolve(root, 'apps/zcode-cli');
const importScript = (name) => import(pathToFileURL(resolve(cliRoot, 'packages/cli/scripts', name)));
const { collectSeaTuiAssets, seaTuiAssetPrefix } = await importScript('sea-tui-assets.mjs');
const { collectSeaPlaywrightAssets, seaPlaywrightAssetPrefix } = await importScript('sea-playwright-assets.mjs');
const agent = resolve(destination, 'agent');
await mkdir(agent, { recursive: true });
await cp(resolve(cliRoot, 'packages/cli/dist/zcode.cjs'), resolve(agent, 'zcode.cjs'));
await cp(resolve(cliRoot, 'packages/cli/dist/provider'), resolve(agent, 'provider'), { recursive: true });

// Upstream's collector preserves package-relative workers, native libraries,
// transitive dependencies, and conflicting versions; copying only index.js fails.
for (const [collector, prefix, suffix] of [
  [collectSeaTuiAssets, seaTuiAssetPrefix, 'tui'],
  [collectSeaPlaywrightAssets, seaPlaywrightAssetPrefix, 'playwright'],
]) {
  const { assets, manifest } = await collector({
    root: cliRoot,
    target: `linux-${arch}`,
    stagingDirectory: resolve(output, `../staging-${arch}-${suffix}`),
  });
  for (const file of manifest.files) {
    const target = resolve(agent, file.path);
    if (!target.startsWith(`${agent}/`)) throw new Error(`Invalid asset path: ${file.path}`);
    await mkdir(dirname(target), { recursive: true });
    await cp(assets[`${prefix}${file.path}`], target);
    await chmod(target, file.mode);
  }
}

// The keyring's platform library is an optional dependency, loaded at runtime.
for (const name of ['keyring', `keyring-linux-${arch}-gnu`]) {
  await cp(resolve(root, 'node_modules/@napi-rs', name), resolve(agent, 'node_modules/@napi-rs', name), { recursive: true });
}
for (const file of ['LICENSE', 'NOTICE.md', 'THIRD-PARTY-NOTICES.md']) {
  await cp(resolve(root, file), resolve(destination, file));
}
const pin = JSON.parse(await readFile(new URL('./source.json', import.meta.url), 'utf8'));
await writeFile(resolve(destination, 'SOURCE.json'), `${JSON.stringify(pin, null, 2)}\n`);

// Preserve the built-in plugin layout used by the CLI's filesystem seeder.
const { collectSeaOfficialPluginAssets, officialSeaPlugins, seaOfficialPluginAssetPrefix } =
  await importScript('sea-official-plugin-assets.mjs');
const { assets: pluginAssets, manifest: plugins } = await collectSeaOfficialPluginAssets({
  root: cliRoot, target: `linux-${arch}`, requireRuntime: true,
  stagingDirectory: resolve(output, `../staging-${arch}-plugins`),
});
for (const plugin of plugins.plugins) {
  const definition = officialSeaPlugins.find((entry) => entry.name === plugin.name);
  for (const file of plugin.files) {
    const target = resolve(agent, definition.rootPath, file.path);
    const key = `${seaOfficialPluginAssetPrefix}${plugin.marketplace}/${plugin.name}/${plugin.version}/${file.path}`;
    await mkdir(dirname(target), { recursive: true });
    await cp(pluginAssets[key], target);
    await chmod(target, file.mode);
  }
}
await cp(resolve(cliRoot, 'packages/bundled-skills'), resolve(agent, 'packages/bundled-skills'), {
  recursive: true, filter: (file) => !file.split('/').includes('node_modules'),
});
const { isSharpRequiredByComputerUse, stageSharpIntoBundledAgents } = await import(pathToFileURL(resolve(root, 'packages/desktop/scripts/sharp-package-assets.mjs')));
for (const plugin of (isSharpRequiredByComputerUse({ desktopPackageRoot: resolve(root, 'packages/desktop') }) ? ['node-repl-host', 'browser-use-plugin'] : [])) {
  stageSharpIntoBundledAgents({
    desktopPackageRoot: resolve(root, 'packages/desktop'),
    glmDir: resolve(agent, 'packages', plugin),
    targetPlatform: { os: 'linux', arch },
  });
}
