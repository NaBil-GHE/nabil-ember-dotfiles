.pragma library

// Pure parsing, validation and selection-state helpers for Ember Settings v2.
// No QML or Plasma imports live here, so the same logic used by the settings
// controller can be exercised directly by Node tests.

var THEMES = ["ember", "nordic", "minimal", "ice"]
var PERFORMANCES = ["balanced", "low"]
var PAGES = ["overview", "appearance", "desktop", "widgets", "launcher", "performance", "backup", "about"]
var SNAPSHOT_NAME = /^[a-zA-Z0-9_-][a-zA-Z0-9_.-]*$/

function stripAnsi(value) {
    return String(value === null || value === undefined ? "" : value)
        .replace(/\u001b\[[0-9;]*m/g, "")
}

function firstLine(value) {
    var text = stripAnsi(value).replace(/\r/g, "").trim()
    if (!text) return ""
    var lines = text.split("\n")
    for (var i = 0; i < lines.length; ++i) {
        var line = lines[i].trim()
        if (line) return line
    }
    return ""
}

function errorText(stdout, stderr, fallback) {
    var message = firstLine(stderr)
    if (!message) message = firstLine(stdout)
    return message || fallback || "Operation failed."
}

function fail(error, extra) {
    var result = { ok: false, error: error }
    if (extra && typeof extra === "object") {
        for (var key in extra) {
            if (Object.prototype.hasOwnProperty.call(extra, key)) result[key] = extra[key]
        }
    }
    return result
}

function isValidTheme(id) {
    return typeof id === "string" && THEMES.indexOf(id) !== -1
}

function isValidPerformance(id) {
    return typeof id === "string" && PERFORMANCES.indexOf(id) !== -1
}

function normalizePage(id) {
    return typeof id === "string" && PAGES.indexOf(id) !== -1 ? id : "overview"
}

function parseUiState(stdout, exitCode, stderr) {
    if (Number(exitCode) !== 0) {
        return fail(errorText(stdout, stderr, "Could not read confirmed settings state."))
    }
    var text = String(stdout === null || stdout === undefined ? "" : stdout)
        .replace(/\r/g, "").trim()
    if (!text) return fail("nabil-os ui-state returned no data.")
    var lines = text.split("\n")
    if (lines.length < 5 || lines.length > 6) {
        return fail("Unexpected response from nabil-os ui-state.")
    }
    var theme = lines[0].trim()
    if (!isValidTheme(theme)) return fail("Unexpected theme value from nabil-os ui-state: " + theme)
    var performance = lines[1].trim()
    if (!isValidPerformance(performance)) {
        return fail("Unexpected performance value from nabil-os ui-state: " + performance)
    }
    var flags = []
    for (var i = 2; i <= 4; ++i) {
        var flag = lines[i].trim()
        if (flag !== "on" && flag !== "off") {
            return fail("Unexpected session flag from nabil-os ui-state: " + flag)
        }
        flags.push(flag === "on")
    }
    var wallpaper = lines.length === 6 ? lines[5].trim() : ""
    if (wallpaper !== "" && wallpaper.indexOf("file://") !== 0) {
        return fail("Unexpected wallpaper value from nabil-os ui-state.")
    }
    return {
        ok: true,
        error: "",
        state: {
            theme: theme,
            performance: performance,
            focusMode: flags[0],
            gamingMode: flags[1],
            automaticAccent: flags[2],
            wallpaperUrl: wallpaper
        }
    }
}

function parseWallpapers(stdout, exitCode, stderr) {
    var code = Number(exitCode)
    var text = stripAnsi(String(stdout === null || stdout === undefined ? "" : stdout))
        .replace(/\r/g, "")
    if (code !== 0) {
        var combined = stripAnsi(String(stderr || "") + "\n" + text)
        if (combined.indexOf("No wallpapers found in") !== -1) {
            return { ok: true, error: "", wallpapers: [], empty: true }
        }
        return fail(errorText(stdout, stderr, "Could not list wallpapers."), { wallpapers: [], empty: false })
    }
    var lines = text.split("\n")
    var wallpapers = []
    var sawHeader = false
    for (var i = 0; i < lines.length; ++i) {
        var line = lines[i].trim()
        if (!line) continue
        if (!sawHeader && /^Wallpapers in .*:$/.test(line)) {
            sawHeader = true
            continue
        }
        var match = line.match(/^(\d+)\.\s+(.*?)(?:\s+★ active)?$/)
        if (!match) {
            return fail("Could not parse the wallpaper list.", { wallpapers: [], empty: false })
        }
        var name = match[2].trim()
        var index = parseInt(match[1], 10)
        if (!name || !isFinite(index) || index < 1) {
            return fail("Could not parse the wallpaper list.", { wallpapers: [], empty: false })
        }
        wallpapers.push({
            index: index,
            name: name,
            active: /\s★ active$/.test(line)
        })
    }
    if (!sawHeader || wallpapers.length === 0) {
        return fail("Unexpected empty response from nabil-os wallpaper list.", { wallpapers: [], empty: false })
    }
    return { ok: true, error: "", wallpapers: wallpapers, empty: false }
}

function isValidSnapshotName(name) {
    return typeof name === "string" && name.length > 0 && SNAPSHOT_NAME.test(name)
}

function validateBackupName(raw) {
    var value = raw === null || raw === undefined ? "" : String(raw).trim()
    if (value === "") return { ok: true, name: "", error: "" }
    if (!isValidSnapshotName(value)) {
        return {
            ok: false,
            name: "",
            error: "Use letters, numbers, dots, dashes or underscores; no slashes or spaces."
        }
    }
    return { ok: true, name: value, error: "" }
}

function parseSnapshots(stdout, exitCode, stderr) {
    if (Number(exitCode) !== 0) {
        return fail(errorText(stdout, stderr, "Could not list backups."), { snapshots: [], empty: false })
    }
    var text = stripAnsi(String(stdout === null || stdout === undefined ? "" : stdout))
        .replace(/\r/g, "").trim()
    if (!text) return fail("nabil-os list returned no data.", { snapshots: [], empty: false })
    if (/^No snapshots found in /.test(text) && text.indexOf("\n") === -1) {
        return { ok: true, error: "", snapshots: [], empty: true }
    }
    var lines = text.split("\n")
    var snapshots = []
    var seen = {}
    for (var i = 0; i < lines.length; ++i) {
        var name = lines[i].trim()
        if (!name) continue
        if (!isValidSnapshotName(name)) {
            return fail("Unexpected snapshot entry: " + name, { snapshots: [], empty: false })
        }
        if (seen[name]) continue
        seen[name] = true
        snapshots.push(name)
    }
    if (snapshots.length === 0) {
        return fail("nabil-os list returned no snapshot entries.", { snapshots: [], empty: false })
    }
    return { ok: true, error: "", snapshots: snapshots, empty: false }
}

function parseBackupResult(stdout, stderr, exitCode) {
    if (Number(exitCode) !== 0) {
        return fail(errorText(stdout, stderr, "Could not create backup."))
    }
    var text = stripAnsi(String(stdout === null || stdout === undefined ? "" : stdout))
        .replace(/\r/g, "")
    var match = text.match(/^Backup saved to (.+)$/m)
    if (!match || !match[1].trim()) {
        return fail("Backup command did not confirm a saved snapshot.")
    }
    return { ok: true, error: "", path: match[1].trim() }
}

function parseRestoreResult(stdout, stderr, exitCode) {
    if (Number(exitCode) !== 0) {
        return fail(errorText(stdout, stderr, "Could not restore snapshot."))
    }
    var text = stripAnsi(String(stdout === null || stdout === undefined ? "" : stdout))
        .replace(/\r/g, "")
    if (text.indexOf("Snapshot restored") === -1) {
        return fail("Restore command did not confirm completion.")
    }
    return { ok: true, error: "" }
}

function validateRestoreRequest(snapshot, snapshots, confirmed, busy) {
    if (busy) return { ok: false, error: "Another operation is in progress." }
    if (!isValidSnapshotName(snapshot)) return { ok: false, error: "Select a valid snapshot first." }
    if (!Array.isArray(snapshots) || snapshots.indexOf(snapshot) === -1) {
        return { ok: false, error: "Snapshot is no longer in the backup list." }
    }
    if (confirmed !== true) {
        return { ok: false, error: "Confirm that restoration overwrites current files." }
    }
    return { ok: true, error: "" }
}

function parseProbe(stdout, exitCode, stderr) {
    if (Number(exitCode) !== 0) {
        return fail(errorText(stdout, stderr, "Could not inspect Ember capabilities."))
    }
    var text = stripAnsi(String(stdout === null || stdout === undefined ? "" : stdout))
        .replace(/\r/g, "")
    var lines = text.split("\n")
    var values = {}
    for (var i = 0; i < lines.length; ++i) {
        var line = lines[i].trim()
        if (!line) continue
        var eq = line.indexOf("=")
        if (eq <= 0) return fail("Could not parse the capability probe response.")
        values[line.slice(0, eq)] = line.slice(eq + 1)
    }
    if (values.settings_probe !== "1") {
        return fail("Incomplete capability probe response.")
    }
    var required = [
        "version", "cli", "qml", "python", "accent", "launcher_apps",
        "component_hud", "component_clock", "component_media",
        "component_controlcenter", "component_launcher",
        "state_file", "state_dir", "launcher_config", "focus_tool",
        "kreadconfig", "systemsettings", "settings_runner",
        "baloo_plugin", "baloo_service", "baloo_status"
    ]
    for (var r = 0; r < required.length; ++r) {
        if (!Object.prototype.hasOwnProperty.call(values, required[r])) {
            return fail("Incomplete capability probe response (missing " + required[r] + ").")
        }
    }
    function flag(key) { return values[key] === "1" }
    var balooStatus = values.baloo_status
    if (balooStatus !== "ok" && balooStatus !== "disabled" && balooStatus !== "missing") {
        return fail("Unexpected Baloo status from capability probe: " + balooStatus)
    }
    var cliAvailable = flag("cli")
    var filesAvailable = flag("baloo_plugin") && flag("baloo_service") && balooStatus === "ok"
    var filesDetail = "Baloo file search is available."
    if (!flag("baloo_plugin")) filesDetail = "Baloo KRunner plugin is not installed."
    else if (!flag("baloo_service")) filesDetail = "Baloo KRunner service is not available."
    else if (balooStatus === "missing") filesDetail = "balooctl6 is not installed."
    else if (balooStatus === "disabled") filesDetail = "Baloo file indexing is disabled."
    var settingsAvailable = flag("settings_runner")
    var version = String(values.version || "").trim()
    if (version.indexOf("\n") !== -1) version = version.split("\n")[0]
    return {
        ok: true,
        error: "",
        meta: {
            version: version,
            capabilities: {
                cli: cliAvailable,
                qml: flag("qml"),
                python: flag("python"),
                accent: flag("accent"),
                launcherApps: flag("launcher_apps"),
                focusTool: flag("focus_tool"),
                kreadconfig: flag("kreadconfig"),
                systemSettings: flag("systemsettings")
            },
            components: {
                hud: flag("component_hud"),
                clock: flag("component_clock"),
                media: flag("component_media"),
                controlCenter: flag("component_controlcenter"),
                launcher: flag("component_launcher")
            },
            config: {
                stateFile: flag("state_file"),
                stateDir: flag("state_dir"),
                launcherConfig: flag("launcher_config")
            },
            providers: [
                {
                    id: "apps",
                    label: "Installed applications",
                    available: true,
                    detail: "Native KDE application model"
                },
                {
                    id: "actions",
                    label: "Ember quick actions",
                    available: cliAvailable,
                    detail: cliAvailable
                        ? "Allowlisted Ember actions"
                        : "nabil-os CLI is not available"
                },
                {
                    id: "files",
                    label: "Local files (Baloo)",
                    available: filesAvailable,
                    detail: filesDetail
                },
                {
                    id: "settings",
                    label: "System Settings",
                    available: settingsAvailable,
                    detail: settingsAvailable
                        ? "Native KRunner System Settings plugin"
                        : "KRunner System Settings plugin is not installed"
                }
            ]
        }
    }
}

function parseAppCatalog(stdout, exitCode, stderr) {
    if (Number(exitCode) !== 0) {
        return fail(errorText(stdout, stderr, "Could not load installed applications."), { apps: [] })
    }
    var parsed
    try {
        parsed = JSON.parse(String(stdout === null || stdout === undefined ? "" : stdout))
    } catch (e) {
        return fail("Could not parse the installed applications list.", { apps: [] })
    }
    if (!Array.isArray(parsed)) {
        return fail("Unexpected installed applications response.", { apps: [] })
    }
    var apps = []
    var seen = {}
    for (var i = 0; i < parsed.length; ++i) {
        var entry = parsed[i]
        if (!entry || typeof entry !== "object") {
            return fail("Invalid application entry in catalog.", { apps: [] })
        }
        var id = typeof entry.id === "string" ? entry.id.trim() : ""
        var title = typeof entry.title === "string" ? entry.title.trim() : ""
        if (id.indexOf("app:") !== 0 || id.length <= 4 || !title || /[\u0000-\u001f\u007f]/.test(id + title)) {
            return fail("Invalid application entry in catalog.", { apps: [] })
        }
        if (seen[id]) continue
        seen[id] = true
        apps.push({ id: id, title: title })
    }
    return { ok: true, error: "", apps: apps }
}

function basenameFromFileUrl(url) {
    var text = String(url === null || url === undefined ? "" : url)
    if (!text) return ""
    if (text.indexOf("file://") === 0) text = text.slice(7)
    try {
        text = decodeURIComponent(text)
    } catch (e) {
        // Keep the raw text when it is not valid percent-encoding.
    }
    var slash = text.lastIndexOf("/")
    return slash === -1 ? text : text.slice(slash + 1)
}

// Selection state for Appearance / Performance: applied is always the last
// confirmed value, pending is an explicit unapplied choice, failed marks the
// operation that failed while applied stays untouched.

function initialSelection() {
    return { applied: "", pending: "", failed: "" }
}

function preferSelection(selection, id, allowed) {
    if (!allowed(id)) return selection
    return {
        applied: selection.applied,
        pending: id === selection.applied ? "" : id,
        failed: ""
    }
}

function cancelSelection(selection) {
    return { applied: selection.applied, pending: "", failed: "" }
}

function confirmSelection(selection, confirmed, requested, allowed) {
    if (!allowed(confirmed)) return selection
    if (confirmed === requested) {
        return { applied: confirmed, pending: "", failed: "" }
    }
    return { applied: confirmed, pending: "", failed: requested }
}

function failSelection(selection, requested) {
    return { applied: selection.applied, pending: "", failed: requested }
}

function syncSelection(selection, confirmed, allowed) {
    if (!allowed(confirmed)) return selection
    if (selection.applied === confirmed) {
        if (selection.pending === confirmed) {
            return { applied: confirmed, pending: "", failed: selection.failed }
        }
        return selection
    }
    return {
        applied: confirmed,
        pending: selection.pending === confirmed ? "" : selection.pending,
        failed: selection.failed === confirmed ? "" : selection.failed
    }
}

// Fixed quick action IDs shared with the Ember Launcher controller. Settings
// only lets users pin/unpin these known IDs; launcherSearch.sanitizeState
// rejects any other value from hand-edited config files.
var LAUNCHER_ACTIONS = [
    { id: "action:settings", title: "Open Ember Settings", description: "Launch the Ember Settings window" },
    { id: "action:theme:ember", title: "Switch theme: Ember", description: "Apply the Ember visual theme" },
    { id: "action:theme:nordic", title: "Switch theme: Nordic", description: "Apply the Nordic visual theme" },
    { id: "action:theme:minimal", title: "Switch theme: Minimal", description: "Apply the Minimal visual theme" },
    { id: "action:theme:ice", title: "Switch theme: Ice", description: "Apply the Obsidian Ice visual theme" },
    { id: "action:perf:balanced", title: "Performance: Balanced", description: "Full visual polish with balanced resources" },
    { id: "action:perf:low", title: "Performance: Low Resource", description: "Disable nonessential visual effects" },
    { id: "action:focus:on", title: "Focus Mode: On", description: "Suppress notifications while working" },
    { id: "action:focus:off", title: "Focus Mode: Off", description: "Restore notifications" },
    { id: "action:gaming:on", title: "Gaming Mode: On", description: "Optimize session responsiveness" },
    { id: "action:gaming:off", title: "Gaming Mode: Off", description: "Restore normal performance mode" },
    { id: "action:system-settings", title: "Open KDE System Settings", description: "Open the native KDE System Settings" }
]

function launcherActionTitle(id) {
    for (var i = 0; i < LAUNCHER_ACTIONS.length; ++i) {
        if (LAUNCHER_ACTIONS[i].id === id) return LAUNCHER_ACTIONS[i].title
    }
    return ""
}

function filterLauncherApps(apps, query) {
    var source = Array.isArray(apps) ? apps : []
    var term = String(query === null || query === undefined ? "" : query).trim().toLowerCase()
    var result = []
    for (var i = 0; i < source.length; ++i) {
        var app = source[i]
        if (!app || typeof app !== "object") continue
        if (!term) {
            result.push(app)
            continue
        }
        var title = String(app.title || "").toLowerCase()
        var id = String(app.id || "").toLowerCase()
        if (title.indexOf(term) !== -1 || id.indexOf(term) !== -1) result.push(app)
    }
    return result
}
