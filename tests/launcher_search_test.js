#!/usr/bin/env node
'use strict';

// Pure Node tests and latency benchmarks for theme/qml/NabilLauncher/launcherSearch.js.
// The library is a QML .pragma library with no QML/Plasma imports, so loading it
// in a VM context exercises exactly the logic used by the preview and Plasmoid.

const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');
const { performance } = require('node:perf_hooks');

const sourcePath = path.resolve(__dirname, '..', 'theme', 'qml', 'NabilLauncher', 'launcherSearch.js');
let source = fs.readFileSync(sourcePath, 'utf8');
assert.match(source, /^\.pragma library/, 'launcherSearch.js must remain a .pragma library');
source = source.replace(/^\.pragma library\s*/, '');
assert(!/^\s*import\s/m.test(source), 'search library must not import QML or Plasma modules');

const ctx = {
    console,
    Date,
    Math,
    JSON,
    Number,
    String,
    Array,
    Object,
    isFinite,
    parseInt,
    parseFloat,
};
vm.createContext(ctx);
vm.runInContext(source, ctx, { filename: sourcePath });
const S = ctx;

function makeItem(overrides) {
    return S.prepareItem(Object.assign({
        id: 'app:test.desktop',
        category: 'apps',
        title: 'Test',
        genericName: '',
        description: '',
        keywords: [],
    }, overrides));
}

function plain(value) {
    return JSON.parse(JSON.stringify(value));
}

function ids(items) {
    return Array.from(items, (item) => item.id);
}

// --- normalization / tokenization -----------------------------------------
assert.equal(S.normalizeText('  Café  ΔΕ  '), 'cafe δε');
assert.equal(S.normalizeText(null), '');
assert.deepEqual(plain(S.tokenizeQuery('  File   Manager file ')), ['file', 'manager']);

// --- match types and deterministic ordering --------------------------------
assert.equal(S.matchType('dolphin', 'dolphin').type, 'exact');
assert.equal(S.matchType('dolphin', 'dolph').type, 'prefix');
assert.equal(S.matchType('system settings', 'settings').type, 'word');
assert.equal(S.matchType('dolphin', 'lph').type, 'substring');
assert.equal(S.matchType('dolphin', 'dlphn').type, 'fuzzy');
assert.equal(S.matchType('dolphin', 'dnlfn'), null, 'fuzzy matching must preserve character order');
assert.equal(S.matchType('dolphin', 'zzz'), null);

const fixtures = [
    makeItem({ id: 'app:kate.desktop', title: 'Kate', description: 'Advanced text editor', keywords: ['editor', 'code'] }),
    makeItem({
        id: 'app:dolphin.desktop',
        title: 'Dolphin',
        genericName: 'File Manager',
        description: 'Manage files and folders',
        keywords: ['files', 'folders'],
    }),
    makeItem({ id: 'app:konsole.desktop', title: 'Konsole', genericName: 'Terminal', description: 'Terminal emulator' }),
    makeItem({
        id: 'action:theme:ember',
        category: 'actions',
        title: 'Switch theme: Ember',
        description: 'Apply the Ember visual theme',
        keywords: ['theme', 'ember', 'appearance'],
    }),
];

assert.deepEqual(ids(S.rankItems(fixtures, 'dolph', 'all', { limit: 10 })), ['app:dolphin.desktop']);
assert.deepEqual(ids(S.rankItems(fixtures, 'file manager', 'all')), ['app:dolphin.desktop']);
assert.deepEqual(ids(S.rankItems(fixtures, 'folders', 'all')), ['app:dolphin.desktop']);
assert.deepEqual(ids(S.rankItems(fixtures, 'editor', 'all')), ['app:kate.desktop']);
assert.deepEqual(ids(S.rankItems(fixtures, 'apply ember', 'all')), ['action:theme:ember']);
assert.deepEqual(ids(S.rankItems(fixtures, 'dlphn', 'all')), ['app:dolphin.desktop']);
assert.deepEqual(ids(S.rankItems(fixtures, 'dln', 'all')), ['app:dolphin.desktop']);
assert.deepEqual(ids(S.rankItems(fixtures, 'zzzz', 'all')), []);
assert.deepEqual(ids(S.rankItems(fixtures, 'ember', 'actions')), ['action:theme:ember']);
assert.deepEqual(ids(S.rankItems(fixtures, 'dolphin', 'actions')), []);

// Deterministic category browse ordering and opt-in source-order preservation.
assert.deepEqual(ids(S.rankItems(fixtures, '', 'all', { limit: 10 })),
    ['app:dolphin.desktop', 'app:kate.desktop', 'app:konsole.desktop', 'action:theme:ember']);
assert.deepEqual(ids(S.rankItems(fixtures, '', 'all', { limit: 10, preserveOrder: true })),
    ['app:kate.desktop', 'app:dolphin.desktop', 'app:konsole.desktop', 'action:theme:ember']);

// Deduplication across providers (stable dedupeKey wins in source order).
const duplicates = [
    makeItem({ id: 'app:dup.desktop', dedupeKey: 'shared', title: 'Duplicate App' }),
    makeItem({ id: 'settings:dup', dedupeKey: 'shared', title: 'Duplicate Setting', category: 'settings' }),
    makeItem({ id: 'app:dup.desktop', title: 'Duplicate App Again' }),
];
assert.deepEqual(ids(S.rankItems(duplicates, 'duplicate', 'all')), ['app:dup.desktop']);

// Limit clamping.
const many = [];
for (let i = 0; i < 140; i += 1) {
    many.push(makeItem({ id: `app:tool-${i}.desktop`, title: `Tool ${String(i).padStart(3, '0')}` }));
}
assert.equal(S.rankItems(many, '', 'all').length, S.DEFAULT_LIMIT);
assert.equal(S.rankItems(many, '', 'all', { limit: 500 }).length, S.MAX_LIMIT);
assert.equal(S.rankItems(many, '', 'all', { limit: 0 }).length, S.DEFAULT_LIMIT);

// --- highlighting -----------------------------------------------------------
const segments = S.highlightSegments('Dolphin File Manager', 'file');
assert.deepEqual(plain(segments.map((part) => [part.text, part.match])),
    [['Dolphin ', false], ['File', true], [' Manager', false]]);
const accented = S.highlightSegments('Café Menu', 'cafe');
assert.equal(accented[0].text, 'Café');
assert.equal(accented[0].match, true);
const markup = S.highlightMarkup('<b>Dolphin</b>', 'dolph', '#ff0000');
assert(markup.includes('&lt;b&gt;'));
assert(markup.includes('<font color="#ff0000"><b>Dolph</b></font>'));
assert.deepEqual(plain(S.highlightSegments('Plain', 'zzz')), [{ text: 'Plain', match: false }]);

assert.equal(S.fallbackTitleFromId('app:org.kde.dolphin.desktop'), 'Dolphin');
assert.equal(S.fallbackTitleFromId('app:org.kde.kate'), 'Kate');
assert.equal(S.fallbackTitleFromId(''), 'Unavailable app');

// --- bounded local state ----------------------------------------------------
let state = S.defaultState();
assert.deepEqual(plain(state), {
    version: S.STATE_VERSION,
    pinned: [],
    history: [],
    historyEnabled: true,
});

state = S.togglePinned(state, 'app:org.kde.dolphin.desktop');
state = S.togglePinned(state, 'action:settings');
assert.equal(S.isPinned(state, 'app:org.kde.dolphin.desktop'), true);
assert.equal(S.isPinned(state, 'action:settings'), true);
state = S.togglePinned(state, 'app:org.kde.dolphin.desktop');
assert.equal(S.isPinned(state, 'app:org.kde.dolphin.desktop'), false);
state = S.setPinned(state, 'settings:not-allowed', true);
state = S.setPinned(state, 'app:org.kde.kate.desktop', true);
assert.deepEqual(plain(state.pinned), ['action:settings', 'app:org.kde.kate.desktop']);

for (let i = 0; i < 40; i += 1) {
    state = S.togglePinned(state, `app:pin-${i}.desktop`);
}
assert.equal(state.pinned.length, S.MAX_PINNED);
assert.equal(new Set(state.pinned).size, state.pinned.length);

state = S.setPinned(state, 'app:org.kde.kate.desktop', false);
state = S.setPinned(state, 'app:org.kde.kate.desktop', true);

// Only launcher app launches are recorded, bounded and rate-limited by history cap.
state = S.recordLaunch(state, 'action:settings', 100);
assert.equal(state.history.length, 0, 'actions must not enter recent app history');
state = S.recordLaunch(state, 'app:org.kde.dolphin.desktop', 100);
state = S.recordLaunch(state, 'app:org.kde.dolphin.desktop', 200);
state = S.recordLaunch(state, 'app:org.kde.konsole.desktop', 150);
assert.equal(state.history.length, 2);
assert.equal(S.recentAppIds(state, 8)[0], 'app:org.kde.dolphin.desktop');
assert.equal(S.frequentAppIds(state, 8)[0], 'app:org.kde.dolphin.desktop');

for (let i = 0; i < 100; i += 1) {
    state = S.recordLaunch(state, `app:history-${i}.desktop`, 1000 + i);
}
assert.equal(state.history.length, S.MAX_HISTORY);
assert.equal(S.recentAppIds(state, 8)[0], 'app:history-99.desktop');

const serialized = S.serializeState(state);
const parsed = S.parseState(serialized);
assert.equal(parsed.pinned.length, state.pinned.length);
assert.equal(parsed.history.length, S.MAX_HISTORY);
assert.equal(S.parseState('{bad json').pinned.length, 0);
assert.equal(S.parseState('[]').history.length, 0);
assert.equal(S.parseState(null).historyEnabled, true);

const sanitized = S.parseState(JSON.stringify({
    version: 99,
    pinned: ['app:ok.desktop', 'app:ok.desktop', 'file:/nope', 12, ''].concat(
        Array.from({ length: 50 }, (_, i) => `app:extra-${i}.desktop`)
    ),
    history: [
        { id: 'action:settings', count: 5, lastUsed: 5 },
        { id: 'app:good.desktop', count: -3, lastUsed: -1 },
        { id: 'app:good.desktop', count: 99, lastUsed: 10 },
        { id: 'app:cap.desktop', count: 100000, lastUsed: 9007199254740999 },
        null,
        'bad',
    ],
    historyEnabled: 'yes',
}));
assert.equal(sanitized.version, S.STATE_VERSION);
assert.equal(sanitized.pinned.length, Math.min(S.MAX_PINNED, 51));
assert(sanitized.pinned.every((id) => id === 'app:ok.desktop' || id.startsWith('app:extra-')));
assert.equal(sanitized.historyEnabled, true);
assert.deepEqual(plain(sanitized.history.map((entry) => entry.id)).sort(), ['app:cap.desktop', 'app:good.desktop']);
assert.equal(sanitized.history.find((entry) => entry.id === 'app:good.desktop').count, 1);
assert.equal(sanitized.history.find((entry) => entry.id === 'app:cap.desktop').count, S.MAX_HISTORY_COUNT);

const disabled = S.setHistoryEnabled(state, false);
assert.equal(disabled.historyEnabled, false);
assert.equal(S.recordLaunch(disabled, 'app:another.desktop', 5000).history.length, disabled.history.length);
assert.equal(S.clearHistory(disabled).history.length, 0);

// --- synthetic latency benchmarks (100 / 500 / 1000 apps) -------------------
function makeDataset(count) {
    const words = ['dolphin', 'kate', 'konsole', 'gwenview', 'spectacle', 'firefox', 'ark', 'kcalc',
        'okular', 'kdenlive', 'elisa', 'system', 'settings', 'developer', 'terminal', 'editor'];
    const items = [];
    for (let i = 0; i < count; i += 1) {
        const base = words[i % words.length];
        items.push(makeItem({
            id: `app:bench-${i}.desktop`,
            title: `${base.charAt(0).toUpperCase()}${base.slice(1)} Tool ${i}`,
            genericName: i % 4 === 0 ? 'File Manager' : 'Utility',
            description: `Synthetic benchmark application ${i} for ${base}`,
            keywords: ['benchmark', base, `tool-${i % 17}`],
        }));
    }
    return items;
}

const queries = ['dolph', 'dev tool 5', 'dlphn', 'zzzz-no-match'];
const perfSummary = [];
for (const count of [100, 500, 1000]) {
    const dataset = makeDataset(count);
    const iterations = 30;
    const samples = [];
    let resultSamples = 0;
    for (let iter = 0; iter < iterations; iter += 1) {
        const query = queries[iter % queries.length];
        const start = performance.now();
        const ranked = S.rankItems(dataset, query, 'all', { limit: 60 });
        const elapsed = performance.now() - start;
        samples.push(elapsed);
        resultSamples += ranked.length;
    }
    samples.sort((a, b) => a - b);
    const avg = samples.reduce((sum, value) => sum + value, 0) / samples.length;
    const p95 = samples[Math.min(samples.length - 1, Math.floor(samples.length * 0.95))];
    perfSummary.push({ count, avg, p95, resultSamples });
    assert(avg < 25, `average search latency too high for ${count} apps: ${avg.toFixed(3)} ms`);
    assert(p95 < 80, `p95 search latency too high for ${count} apps: ${p95.toFixed(3)} ms`);
}

console.log('LAUNCHER_SEARCH_TESTS_OK');
for (const entry of perfSummary) {
    console.log(
        `LAUNCHER_PERF apps=${entry.count} avg=${entry.avg.toFixed(3)}ms p95=${entry.p95.toFixed(3)}ms`
    );
}
