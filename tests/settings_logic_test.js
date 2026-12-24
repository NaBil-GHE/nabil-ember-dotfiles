#!/usr/bin/env node
'use strict';

// Pure Node tests for theme/qml/NabilSettings/settingsLogic.js and its shared
// launcher-state contract. Both files are QML .pragma libraries with no QML or
// Plasma imports, so loading them in a VM exercises the exact controller logic.

const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');

function loadLibrary(relativePath, name) {
    const sourcePath = path.resolve(__dirname, '..', relativePath);
    let source = fs.readFileSync(sourcePath, 'utf8');
    assert.match(source, /^\.pragma library/, `${name} must remain a .pragma library`);
    source = source.replace(/^\.pragma library\s*/, '');
    assert(!/^\s*import\s/m.test(source), `${name} must not import QML or Plasma modules`);
    const ctx = {
        console,
        Date,
        Math,
        JSON,
        Number,
        String,
        Array,
        Object,
        RegExp,
        isFinite,
        parseInt,
        parseFloat,
        decodeURIComponent,
    };
    vm.createContext(ctx);
    vm.runInContext(source, ctx, { filename: sourcePath });
    return ctx;
}

const Logic = loadLibrary('theme/qml/NabilSettings/settingsLogic.js', 'settingsLogic.js');
const Search = loadLibrary('theme/qml/NabilLauncher/launcherSearch.js', 'launcherSearch.js');

function plain(value) {
    return JSON.parse(JSON.stringify(value));
}

// --- basic normalization / errors -----------------------------------------
assert.equal(Logic.stripAnsi('\u001b[31mCrimson\u001b[0m'), 'Crimson');
assert.equal(Logic.firstLine('\n  first  \nsecond'), 'first');
assert.equal(Logic.errorText('', '  bad thing  ', 'fallback'), 'bad thing');
assert.equal(Logic.errorText('\u001b[31mstdout error\u001b[0m', '', 'fallback'), 'stdout error');
assert.equal(Logic.errorText('', '', 'fallback'), 'fallback');

assert.equal(Logic.normalizePage('appearance'), 'appearance');
assert.equal(Logic.normalizePage('backup'), 'backup');
assert.equal(Logic.normalizePage('not-a-page'), 'overview');
assert.equal(Logic.normalizePage(null), 'overview');
assert.deepEqual(plain(Logic.THEMES), ['ember', 'nordic', 'minimal', 'ice']);
assert.deepEqual(plain(Logic.PERFORMANCES), ['balanced', 'low']);

// --- ui-state parsing ------------------------------------------------------
let state = Logic.parseUiState('ember\nbalanced\noff\noff\non\nfile:///home/a/My%20Wall.png\n', 0, '');
assert.equal(state.ok, true);
assert.deepEqual(plain(state.state), {
    theme: 'ember',
    performance: 'balanced',
    focusMode: false,
    gamingMode: false,
    automaticAccent: true,
    wallpaperUrl: 'file:///home/a/My%20Wall.png',
});
state = Logic.parseUiState('ice\nlow\non\noff\noff\n', 0, '');
assert.equal(state.ok, true);
assert.equal(state.state.theme, 'ice');
assert.equal(state.state.performance, 'low');
assert.equal(state.state.focusMode, true);
assert.equal(state.state.wallpaperUrl, '');

assert.equal(Logic.parseUiState('', 1, 'nabil-os missing').ok, false);
assert.equal(Logic.parseUiState('', 1, 'nabil-os missing').error, 'nabil-os missing');
assert.equal(Logic.parseUiState('', 0, '').ok, false);
assert.equal(Logic.parseUiState('ember\nbalanced\noff\noff\non\n', 0, '').ok, true);
assert.equal(Logic.parseUiState('ember\nbalanced\noff\non', 0, '').ok, false, 'missing flags');
assert.equal(Logic.parseUiState('purple\nbalanced\noff\noff\non', 0, '').ok, false, 'invalid theme');
assert.equal(Logic.parseUiState('ember\nultra\noff\noff\non', 0, '').ok, false, 'invalid performance');
assert.equal(Logic.parseUiState('ember\nbalanced\nmaybe\noff\non', 0, '').ok, false, 'invalid flag');
assert.equal(Logic.parseUiState('ember\nbalanced\noff\noff\non\nhttps://x', 0, '').ok, false, 'invalid url');
assert.equal(Logic.parseUiState('ember\nbalanced\noff\noff\non\n\n', 0, '').ok, true, 'trailing blank lines ignored');

// --- wallpaper parsing -----------------------------------------------------
const wallpaperOutput = [
    'Wallpapers in /home/me/Pictures/Wallpapers:',
    '\u001b[31m  1. ember dusk.png ★ active\u001b[0m',
    '  2. nordic-fjord.jpg',
    '  3. minimal.webp',
    '',
].join('\n');
const wallpapers = Logic.parseWallpapers(wallpaperOutput, 0, '');
assert.equal(wallpapers.ok, true);
assert.equal(wallpapers.empty, false);
assert.deepEqual(plain(wallpapers.wallpapers), [
    { index: 1, name: 'ember dusk.png', active: true },
    { index: 2, name: 'nordic-fjord.jpg', active: false },
    { index: 3, name: 'minimal.webp', active: false },
]);
const noWallpapers = Logic.parseWallpapers('', 1, 'No wallpapers found in /home/me/Pictures/Wallpapers\n');
assert.deepEqual(plain(noWallpapers), { ok: true, error: '', wallpapers: [], empty: true });
assert.equal(Logic.parseWallpapers('Wallpapers in /x:', 0, '').ok, false, 'empty header only');
assert.equal(Logic.parseWallpapers('  1. a.png', 0, '').ok, false, 'missing header');
assert.equal(Logic.parseWallpapers('Wallpapers in /x:\nbad line', 0, '').ok, false, 'bad entry');
assert.equal(Logic.parseWallpapers('Wallpapers in /x:\n 0. zero.png', 0, '').ok, false, 'index zero');
assert.equal(Logic.parseWallpapers('', 1, 'permission denied').ok, false);

// --- backup / restore parsing and safeguards -------------------------------
assert.equal(Logic.isValidSnapshotName('manual_1.0-a'), true);
assert.equal(Logic.isValidSnapshotName('.hidden'), false);
assert.equal(Logic.isValidSnapshotName('has space'), false);
assert.equal(Logic.isValidSnapshotName('../escape'), false);
assert.equal(Logic.isValidSnapshotName(''), false);
assert.deepEqual(plain(Logic.validateBackupName('  ')), { ok: true, name: '', error: '' });
assert.deepEqual(plain(Logic.validateBackupName('  my-backup.1 ')), { ok: true, name: 'my-backup.1', error: '' });
assert.equal(Logic.validateBackupName('bad name').ok, false);
assert.equal(Logic.validateBackupName('a/b').ok, false);

const snapshots = Logic.parseSnapshots('\u001b[32msnap-one\u001b[0m\nsnap-two\nsnap-one\n', 0, '');
assert.equal(snapshots.ok, true);
assert.deepEqual(plain(snapshots.snapshots), ['snap-one', 'snap-two']);
const emptySnapshots = Logic.parseSnapshots('No snapshots found in /home/me/.local/state/nabil-ember/snapshots\n', 0, '');
assert.deepEqual(plain(emptySnapshots), { ok: true, error: '', snapshots: [], empty: true });
assert.equal(Logic.parseSnapshots('', 1, 'list failed').ok, false);
assert.equal(Logic.parseSnapshots('', 0, '').ok, false);
assert.equal(Logic.parseSnapshots('bad/name\n', 0, '').ok, false);

const backup = Logic.parseBackupResult('Backup saved to /home/me/.local/state/nabil-ember/snapshots/snap-one\n', '', 0);
assert.deepEqual(plain(backup), { ok: true, error: '', path: '/home/me/.local/state/nabil-ember/snapshots/snap-one' });
assert.equal(Logic.parseBackupResult('', 'disk full', 1).ok, false);
assert.equal(Logic.parseBackupResult('something else', '', 0).ok, false, 'missing confirmation line');
assert.equal(Logic.parseRestoreResult('Snapshot restored. Log out and back in.', '', 0).ok, true);
assert.equal(Logic.parseRestoreResult('Snapshot restored', 'warning', 1).ok, false);
assert.equal(Logic.parseRestoreResult('done', '', 0).ok, false);

// Destructive restore requires a valid name, a currently listed snapshot and
// explicit confirmation, checked in that order.
assert.deepEqual(plain(Logic.validateRestoreRequest('snap-one', ['snap-one'], true, true)),
    { ok: false, error: 'Another operation is in progress.' });
assert.equal(Logic.validateRestoreRequest('../bad', ['snap-one'], true, false).ok, false);
assert.equal(Logic.validateRestoreRequest('missing', ['snap-one'], true, false).ok, false);
assert.equal(Logic.validateRestoreRequest('snap-one', ['snap-one'], false, false).ok, false);
assert.equal(Logic.validateRestoreRequest('snap-one', ['snap-one'], 'yes', false).ok, false);
assert.deepEqual(plain(Logic.validateRestoreRequest('snap-one', ['snap-one'], true, false)),
    { ok: true, error: '' });

// --- capability probe / app catalog ----------------------------------------
function probeText(overrides) {
    const values = Object.assign({
        settings_probe: '1',
        version: '2.4.0',
        cli: '1',
        qml: '1',
        python: '1',
        accent: '1',
        launcher_apps: '1',
        component_hud: '1',
        component_clock: '1',
        component_media: '1',
        component_controlcenter: '1',
        component_launcher: '1',
        state_file: '1',
        state_dir: '1',
        launcher_config: '1',
        focus_tool: '1',
        kreadconfig: '1',
        systemsettings: '1',
        settings_runner: '1',
        baloo_plugin: '1',
        baloo_service: '1',
        baloo_status: 'ok',
    }, overrides || {});
    return Object.keys(values).map((key) => `${key}=${values[key]}`).join('\n') + '\n';
}

let probe = Logic.parseProbe(probeText(), 0, '');
assert.equal(probe.ok, true);
assert.equal(probe.meta.version, '2.4.0');
assert.deepEqual(plain(probe.meta.capabilities), {
    cli: true, qml: true, python: true, accent: true, launcherApps: true,
    focusTool: true, kreadconfig: true, systemSettings: true,
});
assert.deepEqual(plain(probe.meta.components), {
    hud: true, clock: true, media: true, controlCenter: true, launcher: true,
});
assert.deepEqual(plain(probe.meta.config), { stateFile: true, stateDir: true, launcherConfig: true });
assert.equal(probe.meta.providers.length, 4);
assert.equal(probe.meta.providers.find((p) => p.id === 'files').available, true);
assert.equal(probe.meta.providers.find((p) => p.id === 'settings').available, true);

probe = Logic.parseProbe(probeText({
    version: '', accent: '0', launcher_apps: '0', focus_tool: '0',
    baloo_plugin: '0', baloo_status: 'disabled', settings_runner: '0',
}), 0, '');
assert.equal(probe.ok, true);
assert.equal(probe.meta.version, '');
assert.equal(probe.meta.capabilities.accent, false);
assert.equal(probe.meta.providers.find((p) => p.id === 'actions').available, true);
assert.equal(probe.meta.providers.find((p) => p.id === 'files').available, false);
assert.match(probe.meta.providers.find((p) => p.id === 'files').detail, /not installed/);
assert.equal(probe.meta.providers.find((p) => p.id === 'settings').available, false);

probe = Logic.parseProbe(probeText({ baloo_status: 'disabled' }), 0, '');
assert.match(probe.meta.providers.find((p) => p.id === 'files').detail, /disabled/);
probe = Logic.parseProbe(probeText({ baloo_status: 'missing' }), 0, '');
assert.match(probe.meta.providers.find((p) => p.id === 'files').detail, /balooctl6/);
probe = Logic.parseProbe(probeText({ cli: '0' }), 0, '');
assert.equal(probe.meta.providers.find((p) => p.id === 'actions').available, false);

const missingProbeKey = probeText();
assert.equal(Logic.parseProbe(missingProbeKey.replace(/^state_dir=.*\n/m, ''), 0, '').ok, false);
assert.equal(Logic.parseProbe(probeText({ settings_probe: '0' }), 0, '').ok, false);
assert.equal(Logic.parseProbe(probeText({ baloo_status: 'weird' }), 0, '').ok, false);
assert.equal(Logic.parseProbe(probeText(), 1, 'probe failed').ok, false);
assert.equal(Logic.parseProbe('no equals sign\n', 0, '').ok, false);

let catalog = Logic.parseAppCatalog(JSON.stringify([
    { id: 'app:dolphin.desktop', title: 'Dolphin' },
    { id: 'app:kate.desktop', title: 'Kate' },
    { id: 'app:dolphin.desktop', title: 'Duplicate' },
]), 0, '');
assert.equal(catalog.ok, true);
assert.deepEqual(plain(catalog.apps), [
    { id: 'app:dolphin.desktop', title: 'Dolphin' },
    { id: 'app:kate.desktop', title: 'Kate' },
]);
assert.equal(Logic.parseAppCatalog('[]', 0, '').ok, true);
assert.equal(Logic.parseAppCatalog('[]', 0, '').apps.length, 0);
assert.equal(Logic.parseAppCatalog('{bad', 0, '').ok, false);
assert.equal(Logic.parseAppCatalog('{}', 0, '').ok, false);
assert.equal(Logic.parseAppCatalog(JSON.stringify([{ id: 'file:/x', title: 'Bad' }]), 0, '').ok, false);
assert.equal(Logic.parseAppCatalog(JSON.stringify([{ id: 'app:x', title: '' }]), 0, '').ok, false);
assert.equal(Logic.parseAppCatalog(JSON.stringify([{ id: 'app:x', title: 'Ok\nBad' }]), 0, '').ok, false);
assert.equal(Logic.parseAppCatalog('[]', 1, 'python failed').ok, false);

// --- file URL basename ------------------------------------------------------
assert.equal(Logic.basenameFromFileUrl('file:///home/me/Pictures/Wallpapers/ember%20dusk.png'), 'ember dusk.png');
assert.equal(Logic.basenameFromFileUrl('file:///home/me/%E2%9C%A8.png'), '✨.png');
assert.equal(Logic.basenameFromFileUrl('file:///bad%ZZname.png'), 'bad%ZZname.png');
assert.equal(Logic.basenameFromFileUrl(''), '');

// --- selection state machine ------------------------------------------------
const allowedTheme = Logic.isValidTheme;
let selection = Logic.initialSelection();
assert.deepEqual(plain(selection), { applied: '', pending: '', failed: '' });
selection = { applied: 'ember', pending: '', failed: '' };
assert.deepEqual(plain(Logic.preferSelection(selection, 'nordic', allowedTheme)),
    { applied: 'ember', pending: 'nordic', failed: '' });
assert.deepEqual(plain(Logic.preferSelection(selection, 'ember', allowedTheme)),
    { applied: 'ember', pending: '', failed: '' });
assert.deepEqual(plain(Logic.preferSelection(selection, 'not-a-theme', allowedTheme)),
    { applied: 'ember', pending: '', failed: '' });
assert.deepEqual(plain(Logic.preferSelection({ applied: 'ember', pending: '', failed: 'ice' }, 'nordic', allowedTheme)),
    { applied: 'ember', pending: 'nordic', failed: '' }, 'new selection clears prior failure');
assert.deepEqual(plain(Logic.cancelSelection({ applied: 'ember', pending: 'nordic', failed: 'ice' })),
    { applied: 'ember', pending: '', failed: '' });

assert.deepEqual(plain(Logic.confirmSelection(
    { applied: 'ember', pending: 'nordic', failed: '' }, 'nordic', 'nordic', allowedTheme)),
    { applied: 'nordic', pending: '', failed: '' });
assert.deepEqual(plain(Logic.confirmSelection(
    { applied: 'ember', pending: 'nordic', failed: '' }, 'ember', 'nordic', allowedTheme)),
    { applied: 'ember', pending: '', failed: 'nordic' });
assert.deepEqual(plain(Logic.confirmSelection(
    { applied: 'ember', pending: 'nordic', failed: '' }, 'bogus', 'nordic', allowedTheme)),
    { applied: 'ember', pending: 'nordic', failed: '' });
assert.deepEqual(plain(Logic.failSelection({ applied: 'ember', pending: 'nordic', failed: '' }, 'nordic')),
    { applied: 'ember', pending: '', failed: 'nordic' });

// A stale/late confirmed refresh still updates applied state and preserves an
// unrelated pending choice, while clearing matching pending/failed flags.
assert.deepEqual(plain(Logic.syncSelection(
    { applied: 'ember', pending: 'ice', failed: 'nordic' }, 'nordic', allowedTheme)),
    { applied: 'nordic', pending: 'ice', failed: '' });
assert.deepEqual(plain(Logic.syncSelection(
    { applied: 'ember', pending: 'ice', failed: '' }, 'ember', allowedTheme)),
    { applied: 'ember', pending: 'ice', failed: '' });
assert.deepEqual(plain(Logic.syncSelection(
    { applied: 'ember', pending: 'ice', failed: '' }, 'ice', allowedTheme)),
    { applied: 'ice', pending: '', failed: '' });
assert.deepEqual(plain(Logic.syncSelection(
    { applied: 'ember', pending: 'ice', failed: '' }, 'invalid', allowedTheme)),
    { applied: 'ember', pending: 'ice', failed: '' });

// --- launcher allowlist and filtering --------------------------------------
const actionIds = Logic.LAUNCHER_ACTIONS.map((entry) => entry.id);
assert.equal(new Set(actionIds).size, actionIds.length, 'launcher action IDs must be unique');
assert.equal(actionIds.length, 12);
assert.equal(Logic.launcherActionTitle('action:settings'), 'Open Ember Settings');
assert.equal(Logic.launcherActionTitle('action:unknown'), '');
assert(actionIds.every((id) => Search.isPinnableId(id)));

assert.equal(Search.isPinnableId('app:dolphin.desktop'), true);
assert.equal(Search.isPinnableId('action:settings'), true);
assert.equal(Search.isPinnableId('file:/home/me/x'), false);
assert.equal(Search.isTrackedAppId('action:settings'), false);

const apps = [
    { id: 'app:dolphin.desktop', title: 'Dolphin' },
    { id: 'app:kate.desktop', title: 'Kate' },
    { id: 'app:org.kde.konsole.desktop', title: 'Konsole' },
    null,
];
assert.deepEqual(plain(Logic.filterLauncherApps(apps, '').map((a) => a.id)),
    ['app:dolphin.desktop', 'app:kate.desktop', 'app:org.kde.konsole.desktop']);
assert.deepEqual(plain(Logic.filterLauncherApps(apps, '  KATE ').map((a) => a.id)), ['app:kate.desktop']);
assert.deepEqual(plain(Logic.filterLauncherApps(apps, 'kde').map((a) => a.id)), ['app:org.kde.konsole.desktop']);
assert.deepEqual(plain(Logic.filterLauncherApps(apps, 'zzz')), []);
assert.deepEqual(plain(Logic.filterLauncherApps(null, 'x')), []);

// --- shared launcher state contract ----------------------------------------
// Settings and Launcher must agree on schema, sanitization and serialization.
let launcher = Search.defaultState();
launcher = Search.setHistoryEnabled(launcher, false);
assert.equal(launcher.historyEnabled, false);
launcher = Search.recordLaunch(launcher, 'app:kate.desktop', 10);
assert.equal(launcher.history.length, 0, 'disabled history must not record launches');
launcher = Search.setHistoryEnabled(launcher, true);
launcher = Search.recordLaunch(launcher, 'app:kate.desktop', 10);
launcher = Search.setPinned(launcher, 'action:settings', true);
launcher = Search.setPinned(launcher, 'app:dolphin.desktop', true);
assert.deepEqual(plain(launcher.pinned), ['action:settings', 'app:dolphin.desktop']);

const raw = Search.serializeState(launcher);
const reparsed = Search.parseState(raw);
assert.deepEqual(plain(reparsed), plain(launcher));
assert.deepEqual(plain(JSON.parse(raw)), plain(launcher));

// Clearing history keeps pins and the history-enabled flag intact.
const cleared = Search.clearHistory(reparsed);
assert.deepEqual(plain(cleared.history), []);
assert.deepEqual(plain(cleared.pinned), plain(reparsed.pinned));
assert.equal(cleared.historyEnabled, true);

// Disabling history keeps existing entries until explicitly cleared.
const disabled = Search.setHistoryEnabled(reparsed, false);
assert.equal(disabled.history.length, reparsed.history.length);
assert.equal(Search.serializeState(Search.parseState(Search.serializeState(disabled))),
    Search.serializeState(disabled));

// Malformed config falls back to defaults and never throws.
assert.deepEqual(plain(Search.parseState('{not json')), plain(Search.defaultState()));
assert.deepEqual(plain(Search.parseState('[1,2,3]')), plain(Search.defaultState()));
assert.deepEqual(plain(Search.parseState('null')), plain(Search.defaultState()));

console.log('SETTINGS_LOGIC_TESTS_OK');
