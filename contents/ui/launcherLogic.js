.pragma library

// Pure launcher helpers shared by Menu.qml / PinnedRow.qml and the QML tests.
// No QML ids or QObjects here so the logic runs under qmltestrunner.

function firstLetter(name) {
    const c = String(name ?? "").trim().charAt(0).toUpperCase();
    return (c >= "A" && c <= "Z") ? c : "";
}

// First model row whose display name starts with `letter` (A-Z), or -1.
// `model` is any QAbstractItemModel-like object: count, index(row, col), data(idx, role).
function firstRowForLetter(model, letter) {
    if (!model || typeof model.count !== "number" || typeof model.index !== "function"
        || typeof model.data !== "function") {
        return -1;
    }
    const want = String(letter ?? "").toUpperCase();
    for (let i = 0; i < model.count; ++i) {
        if (firstLetter(model.data(model.index(i, 0), 0)) === want) {
            return i;
        }
    }
    return -1;
}

// Row index under a pointer y in a uniform-height ListView content area.
// p.y is view-local, so add contentY; clamps to [0, count-1]; -1 when empty.
function reorderTarget(viewY, contentY, rowH, count) {
    if (!(count > 0)) {
        return -1;
    }
    const h = rowH > 0 ? rowH : 1;
    const row = Math.floor((contentY + viewY) / h);
    return Math.max(0, Math.min(count - 1, row));
}

// p = {x, y}; rect = {x, y, width, height}.
function pointInRect(p, rect) {
    return p.x >= rect.x && p.x <= rect.x + rect.width
        && p.y >= rect.y && p.y <= rect.y + rect.height;
}

// Relative luminance (WCAG) of a Qt color-like {r,g,b} with 0..1 channels.
function luminance(c) {
    if (!c || typeof c.r !== "number") {
        return 0;
    }
    const lin = function(v) {
        const x = Math.max(0, Math.min(1, v));
        return x <= 0.03928 ? x / 12.92 : Math.pow((x + 0.055) / 1.055, 2.4);
    };
    return 0.2126 * lin(c.r) + 0.7152 * lin(c.g) + 0.0722 * lin(c.b);
}
