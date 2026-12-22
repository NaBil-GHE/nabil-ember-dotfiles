.pragma library

// Ember Smart Launcher v2 — pure search, ranking, highlighting and bounded
// local state helpers. No QML or Plasma imports live here so the same code can
// be exercised by the standalone preview and by the Node test harness.

var STATE_VERSION = 1
var MAX_PINNED = 32
var MAX_HISTORY = 60
var MAX_HISTORY_COUNT = 9999
var DEFAULT_LIMIT = 60
var MAX_LIMIT = 120
var MAX_ID_LENGTH = 200

var MATCH_SCORES = {
    exact: 1000,
    prefix: 820,
    word: 640,
    substring: 460,
    fuzzy: 260
}

var FIELD_WEIGHTS = {
    title: 1.0,
    generic: 0.56,
    keywords: 0.52,
    description: 0.34
}

function normalizeText(value) {
    if (value === null || value === undefined) return ""
    var text = String(value)
    if (typeof text.normalize === "function") {
        try {
            text = text.normalize("NFKD")
        } catch (e) {
            // Older/limited engines simply keep the original characters.
        }
    }
    text = text.replace(/[\u0300-\u036f]/g, "")
    return text.toLowerCase().replace(/\s+/g, " ").trim()
}

function foldWithMap(value) {
    var original = value === null || value === undefined ? "" : String(value)
    var folded = ""
    var map = []
    for (var i = 0; i < original.length; ++i) {
        var ch = original.charAt(i)
        var normalized = ch
        if (typeof ch.normalize === "function") {
            try {
                normalized = ch.normalize("NFKD")
            } catch (e) {
                normalized = ch
            }
        }
        normalized = normalized.replace(/[\u0300-\u036f]/g, "").toLowerCase()
        for (var j = 0; j < normalized.length; ++j) {
            folded += normalized.charAt(j)
            map.push(i)
        }
    }
    return { text: folded, map: map }
}

function tokenizeQuery(query) {
    var normalized = normalizeText(query)
    if (!normalized) return []
    var parts = normalized.split(" ")
    var tokens = []
    var seen = {}
    for (var i = 0; i < parts.length; ++i) {
        var part = parts[i]
        if (!part || seen[part]) continue
        seen[part] = true
        tokens.push(part)
    }
    return tokens
}

function isWordBoundary(text, index) {
    if (index <= 0) return true
    var previous = text.charAt(index - 1)
    return !/[a-z0-9]/.test(previous)
}

function fuzzyMatch(field, token) {
    if (!field || !token || token.length < 2) return null
    var fieldIndex = 0
    var tokenIndex = 0
    var first = -1
    var last = -1
    var previous = -1
    var gaps = 0
    while (fieldIndex < field.length && tokenIndex < token.length) {
        if (field.charAt(fieldIndex) === token.charAt(tokenIndex)) {
            if (first < 0) first = fieldIndex
            if (previous >= 0) gaps += fieldIndex - previous - 1
            previous = fieldIndex
            last = fieldIndex
            tokenIndex += 1
        }
        fieldIndex += 1
    }
    if (tokenIndex < token.length || first < 0) return null
    var spread = last - first + 1
    if (spread > Math.max(24, token.length * 8)) return null
    var score = MATCH_SCORES.fuzzy - Math.min(140, gaps * 6 + Math.max(0, spread - token.length) * 2)
    if (score < 60) score = 60
    return { type: "fuzzy", score: score, index: first }
}

function matchType(field, token) {
    if (!field || !token) return null
    if (field === token) return { type: "exact", score: MATCH_SCORES.exact, index: 0 }
    if (field.indexOf(token) === 0) return { type: "prefix", score: MATCH_SCORES.prefix, index: 0 }
    var position = field.indexOf(token)
    while (position !== -1) {
        if (isWordBoundary(field, position)) {
            return { type: "word", score: MATCH_SCORES.word, index: position }
        }
        position = field.indexOf(token, position + 1)
    }
    position = field.indexOf(token)
    if (position !== -1) return { type: "substring", score: MATCH_SCORES.substring, index: position }
    if (token.length >= 2) {
        var fuzzy = fuzzyMatch(field, token)
        if (fuzzy) return fuzzy
    }
    return null
}

function buildSearchCache(item) {
    if (!item || typeof item !== "object") {
        return { title: "", generic: "", keywords: "", description: "" }
    }
    var rawKeywords = item.keywords
    var keywordText = ""
    if (Array.isArray(rawKeywords)) keywordText = rawKeywords.join(" ")
    else if (typeof rawKeywords === "string") keywordText = rawKeywords
    return {
        title: normalizeText(item.title !== undefined ? item.title : item.name),
        generic: normalizeText(item.genericName !== undefined ? item.genericName : item.generic),
        keywords: normalizeText(keywordText),
        description: normalizeText(item.description !== undefined ? item.description : item.subtitle)
    }
}

function cloneItem(item) {
    var copy = {}
    if (!item || typeof item !== "object") return copy
    for (var key in item) {
        if (Object.prototype.hasOwnProperty.call(item, key)) copy[key] = item[key]
    }
    return copy
}

function prepareItem(item) {
    var copy = cloneItem(item)
    copy._search = buildSearchCache(copy)
    return copy
}

function getSearchCache(item) {
    if (item && item._search && typeof item._search.title === "string"
            && typeof item._search.description === "string"
            && typeof item._search.keywords === "string"
            && typeof item._search.generic === "string") {
        return item._search
    }
    return buildSearchCache(item)
}

function providerPriority(category) {
    switch (category) {
    case "apps": return 0
    case "actions": return 1
    case "files": return 2
    case "settings": return 3
    default: return 4
    }
}

function scoreItemForTokens(item, tokens, queryNorm) {
    var cache = getSearchCache(item)
    var fields = [
        { name: "title", text: cache.title, weight: FIELD_WEIGHTS.title },
        { name: "generic", text: cache.generic, weight: FIELD_WEIGHTS.generic },
        { name: "keywords", text: cache.keywords, weight: FIELD_WEIGHTS.keywords },
        { name: "description", text: cache.description, weight: FIELD_WEIGHTS.description }
    ]
    var total = 0
    var titleHits = 0
    var allTitle = true
    for (var t = 0; t < tokens.length; ++t) {
        var token = tokens[t]
        var best = null
        for (var f = 0; f < fields.length; ++f) {
            var field = fields[f]
            if (!field.text) continue
            var match = matchType(field.text, token)
            if (!match) continue
            if (match.type === "fuzzy" && field.name === "description") continue
            if (match.type === "fuzzy" && field.name !== "title" && token.length < 3) continue
            var score = match.score * field.weight
            if (!best || score > best.score || (score === best.score && match.index < best.index)) {
                best = {
                    field: field.name,
                    score: score,
                    index: match.index,
                    type: match.type
                }
            }
        }
        if (!best) return null
        total += best.score
        if (best.field === "title") {
            titleHits += 1
            total -= Math.min(24, best.index * 0.3)
        } else {
            allTitle = false
        }
    }
    if (tokens.length > 1) {
        if (cache.title === queryNorm) total += 320
        else if (cache.title.indexOf(queryNorm) === 0) total += 200
        else if (cache.title.indexOf(queryNorm) !== -1) total += 80
        if (allTitle) total += titleHits * 20
    }
    return { score: total, titleHits: titleHits }
}

function compareCandidates(a, b, browseMode, preserveOrder) {
    if (browseMode && preserveOrder) {
        if (a.order !== b.order) return a.order - b.order
    }
    if (!browseMode) {
        if (a.score !== b.score) return b.score - a.score
        if (a.priority !== b.priority) return a.priority - b.priority
        if (a.sortTitle.length !== b.sortTitle.length) return a.sortTitle.length - b.sortTitle.length
    }
    if (a.sortTitle < b.sortTitle) return -1
    if (a.sortTitle > b.sortTitle) return 1
    if (a.priority !== b.priority) return a.priority - b.priority
    if (a.id < b.id) return -1
    if (a.id > b.id) return 1
    return 0
}

function rankItems(items, query, category, options) {
    options = options || {}
    var limit = parseInt(options.limit, 10)
    if (!isFinite(limit) || limit < 1) limit = DEFAULT_LIMIT
    if (limit > MAX_LIMIT) limit = MAX_LIMIT
    var preserveOrder = options.preserveOrder === true
    var activeCategory = category || "all"
    var queryNorm = normalizeText(query || "")
    var tokens = tokenizeQuery(query || "")
    var browseMode = tokens.length === 0
    var source = Array.isArray(items) ? items : []
    var seen = {}
    var seenIds = {}
    var candidates = []

    for (var i = 0; i < source.length; ++i) {
        var item = source[i]
        if (!item || typeof item !== "object") continue
        var itemCategory = item.category || item.provider || "apps"
        if (activeCategory !== "all" && itemCategory !== activeCategory) continue
        var dedupeKey = item.dedupeKey || item.id
        if (!dedupeKey) dedupeKey = itemCategory + "|" + normalizeText(item.title !== undefined ? item.title : item.name)
        if (seen[dedupeKey]) continue
        if (item.id && seenIds[item.id]) continue
        seen[dedupeKey] = true
        if (item.id) seenIds[item.id] = true

        var cache = getSearchCache(item)
        var score = 0
        if (!browseMode) {
            var scored = scoreItemForTokens(item, tokens, queryNorm)
            if (!scored) continue
            score = scored.score
        }
        candidates.push({
            item: item,
            score: score,
            order: i,
            sortTitle: cache.title || normalizeText(item.title !== undefined ? item.title : item.name),
            priority: providerPriority(itemCategory),
            id: String(item.id || "")
        })
    }

    candidates.sort(function (a, b) { return compareCandidates(a, b, browseMode, preserveOrder) })

    var results = []
    for (var j = 0; j < candidates.length && results.length < limit; ++j) {
        var copy = cloneItem(candidates[j].item)
        copy.score = Math.round(candidates[j].score * 1000) / 1000
        results.push(copy)
    }
    return results
}

function highlightSegments(text, query) {
    var original = text === null || text === undefined ? "" : String(text)
    var tokens = tokenizeQuery(query || "")
    if (!original || tokens.length === 0) return [{ text: original, match: false }]

    var folded = foldWithMap(original)
    var marks = []
    for (var t = 0; t < tokens.length; ++t) {
        var token = tokens[t]
        var position = folded.text.indexOf(token)
        while (position !== -1) {
            marks.push({ start: position, end: position + token.length })
            position = folded.text.indexOf(token, position + token.length)
        }
    }
    if (marks.length === 0) return [{ text: original, match: false }]

    marks.sort(function (a, b) {
        if (a.start !== b.start) return a.start - b.start
        return a.end - b.end
    })
    var merged = []
    for (var m = 0; m < marks.length; ++m) {
        var mark = marks[m]
        var mappedStart = folded.map[mark.start]
        var mappedEnd = folded.map[mark.end - 1] + 1
        if (mappedStart === undefined || mappedEnd === undefined || mappedEnd <= mappedStart) continue
        if (merged.length > 0 && mappedStart <= merged[merged.length - 1].end) {
            if (mappedEnd > merged[merged.length - 1].end) merged[merged.length - 1].end = mappedEnd
        } else {
            merged.push({ start: mappedStart, end: Math.min(original.length, mappedEnd) })
        }
    }
    if (merged.length === 0) return [{ text: original, match: false }]

    var segments = []
    var cursor = 0
    for (var k = 0; k < merged.length; ++k) {
        var range = merged[k]
        if (range.start > cursor) segments.push({ text: original.slice(cursor, range.start), match: false })
        segments.push({ text: original.slice(range.start, range.end), match: true })
        cursor = range.end
    }
    if (cursor < original.length) segments.push({ text: original.slice(cursor), match: false })
    return segments
}

function escapeMarkup(text) {
    return String(text)
        .replace(/&/g, "&amp;")
        .replace(/</g, "&lt;")
        .replace(/>/g, "&gt;")
        .replace(/"/g, "&quot;")
}

function highlightMarkup(text, query, color) {
    var segments = highlightSegments(text, query)
    var safeColor = String(color || "#FF3547").replace(/[^#a-zA-Z0-9(),.% ]/g, "")
    var markup = ""
    for (var i = 0; i < segments.length; ++i) {
        var escaped = escapeMarkup(segments[i].text)
        if (segments[i].match) {
            markup += "<font color=\"" + safeColor + "\"><b>" + escaped + "</b></font>"
        } else {
            markup += escaped
        }
    }
    return markup
}

function fallbackTitleFromId(id) {
    var value = String(id || "").replace(/^app:/, "").replace(/\.desktop$/i, "")
    var parts = value.split(/[.\-_]+/)
    var filtered = []
    for (var i = 0; i < parts.length; ++i) {
        if (parts[i]) filtered.push(parts[i])
    }
    var name = filtered.length > 0 ? filtered[filtered.length - 1] : value
    if (!name) return "Unavailable app"
    return name.charAt(0).toUpperCase() + name.slice(1)
}

function defaultState() {
    return { version: STATE_VERSION, pinned: [], history: [], historyEnabled: true }
}

function sanitizeId(value) {
    if (typeof value !== "string") return ""
    var trimmed = value.trim()
    if (trimmed.length === 0 || trimmed.length > MAX_ID_LENGTH) return ""
    if (/[\u0000-\u001f\u007f]/.test(trimmed)) return ""
    return trimmed
}

// Pinned items and launch history use fixed, stable ID namespaces. Reject
// arbitrary strings from a malformed or hand-edited config file.
function isPinnableId(id) {
    return typeof id === "string"
        && (id.indexOf("app:") === 0 || id.indexOf("action:") === 0)
}

function isTrackedAppId(id) {
    return typeof id === "string" && id.indexOf("app:") === 0
}

function sanitizeHistoryEntry(entry) {
    if (!entry || typeof entry !== "object" || Array.isArray(entry)) return null
    var id = sanitizeId(entry.id)
    if (!id) return null
    var count = Number(entry.count)
    if (!isFinite(count) || count < 1) count = 1
    count = Math.min(MAX_HISTORY_COUNT, Math.floor(count))
    var lastUsed = Number(entry.lastUsed)
    if (!isFinite(lastUsed) || lastUsed < 0) lastUsed = 0
    lastUsed = Math.min(9007199254740991, Math.floor(lastUsed))
    return { id: id, count: count, lastUsed: lastUsed }
}

function compareHistoryNewest(a, b) {
    if (a.lastUsed !== b.lastUsed) return b.lastUsed - a.lastUsed
    if (a.id < b.id) return -1
    if (a.id > b.id) return 1
    return 0
}

function sanitizeState(raw) {
    if (!raw || typeof raw !== "object" || Array.isArray(raw)) return defaultState()

    var pinned = []
    var seenPinned = {}
    if (Array.isArray(raw.pinned)) {
        for (var p = 0; p < raw.pinned.length && pinned.length < MAX_PINNED; ++p) {
            var pinId = sanitizeId(raw.pinned[p])
            if (!pinId || !isPinnableId(pinId) || seenPinned[pinId]) continue
            seenPinned[pinId] = true
            pinned.push(pinId)
        }
    }

    var history = []
    var seenHistory = {}
    if (Array.isArray(raw.history)) {
        var processed = 0
        for (var h = 0; h < raw.history.length && processed < 500; ++h) {
            processed += 1
            var parsedEntry = sanitizeHistoryEntry(raw.history[h])
            if (!parsedEntry || !isTrackedAppId(parsedEntry.id)) continue
            if (seenHistory[parsedEntry.id]) continue
            seenHistory[parsedEntry.id] = true
            history.push(parsedEntry)
        }
    }
    history.sort(compareHistoryNewest)
    if (history.length > MAX_HISTORY) history.length = MAX_HISTORY

    var historyEnabled = typeof raw.historyEnabled === "boolean" ? raw.historyEnabled : true
    return {
        version: STATE_VERSION,
        pinned: pinned,
        history: history,
        historyEnabled: historyEnabled
    }
}

function parseState(rawValue) {
    if (typeof rawValue !== "string") return defaultState()
    var trimmed = rawValue.trim()
    if (!trimmed) return defaultState()
    try {
        return sanitizeState(JSON.parse(trimmed))
    } catch (e) {
        return defaultState()
    }
}

function serializeState(state) {
    var sanitized = sanitizeState(state)
    return JSON.stringify({
        version: STATE_VERSION,
        pinned: sanitized.pinned,
        history: sanitized.history,
        historyEnabled: sanitized.historyEnabled
    })
}

function togglePinned(state, id) {
    var sanitized = sanitizeState(state)
    var cleanId = sanitizeId(id)
    if (!cleanId || !isPinnableId(cleanId)) return sanitized
    var index = sanitized.pinned.indexOf(cleanId)
    if (index !== -1) {
        sanitized.pinned.splice(index, 1)
    } else if (sanitized.pinned.length < MAX_PINNED) {
        sanitized.pinned.push(cleanId)
    }
    return sanitized
}

function setPinned(state, id, pinned) {
    var sanitized = sanitizeState(state)
    var cleanId = sanitizeId(id)
    if (!cleanId || !isPinnableId(cleanId)) return sanitized
    var index = sanitized.pinned.indexOf(cleanId)
    if (pinned) {
        if (index === -1 && sanitized.pinned.length < MAX_PINNED) sanitized.pinned.push(cleanId)
    } else if (index !== -1) {
        sanitized.pinned.splice(index, 1)
    }
    return sanitized
}

function recordLaunch(state, id, now) {
    var sanitized = sanitizeState(state)
    var cleanId = sanitizeId(id)
    if (!cleanId || !isTrackedAppId(cleanId) || !sanitized.historyEnabled) return sanitized
    var timestamp = Number(now)
    if (!isFinite(timestamp) || timestamp < 0) timestamp = Date.now()
    timestamp = Math.floor(timestamp)

    var found = false
    for (var i = 0; i < sanitized.history.length; ++i) {
        if (sanitized.history[i].id === cleanId) {
            sanitized.history[i].count = Math.min(MAX_HISTORY_COUNT, sanitized.history[i].count + 1)
            sanitized.history[i].lastUsed = timestamp
            found = true
            break
        }
    }
    if (!found) sanitized.history.push({ id: cleanId, count: 1, lastUsed: timestamp })
    sanitized.history.sort(compareHistoryNewest)
    if (sanitized.history.length > MAX_HISTORY) sanitized.history.length = MAX_HISTORY
    return sanitized
}

function clearHistory(state) {
    var sanitized = sanitizeState(state)
    sanitized.history = []
    return sanitized
}

function setHistoryEnabled(state, enabled) {
    var sanitized = sanitizeState(state)
    sanitized.historyEnabled = !!enabled
    return sanitized
}

function isPinned(state, id) {
    var sanitized = sanitizeState(state)
    var cleanId = sanitizeId(id)
    return cleanId !== "" && isPinnableId(cleanId) && sanitized.pinned.indexOf(cleanId) !== -1
}

function recentAppIds(state, limit) {
    var sanitized = sanitizeState(state)
    var max = parseInt(limit, 10)
    if (!isFinite(max) || max < 1) max = 8
    var ids = []
    for (var i = 0; i < sanitized.history.length && ids.length < max; ++i) {
        ids.push(sanitized.history[i].id)
    }
    return ids
}

function compareHistoryFrequent(a, b) {
    if (a.count !== b.count) return b.count - a.count
    if (a.lastUsed !== b.lastUsed) return b.lastUsed - a.lastUsed
    if (a.id < b.id) return -1
    if (a.id > b.id) return 1
    return 0
}

function frequentAppIds(state, limit) {
    var sanitized = sanitizeState(state)
    var max = parseInt(limit, 10)
    if (!isFinite(max) || max < 1) max = 8
    var sorted = sanitized.history.slice()
    sorted.sort(compareHistoryFrequent)
    var ids = []
    for (var i = 0; i < sorted.length && ids.length < max; ++i) {
        ids.push(sorted[i].id)
    }
    return ids
}
