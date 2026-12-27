.pragma library

// The wire: the order of what stands on it, and where its instruments begin. In units.

// How far the instruments at the right end of the bar reach. The bar writes it down, and the plates that arrive on the
// wire (Strip.qml) read it when they appear.
const reach = { right: 620 };

// Windows in the order they stand on the screen: from left to right and from top to bottom, and the floating ones last.
function order(windows) {
    const place = w => { const own = w.lastIpcObject, [x = 0, y = 0] = own.at ?? []; return [own.floating ? 1 : 0, x, y] };
    return windows.map(w => [place(w), w]).sort(([a], [b]) => a[0] - b[0] || a[1] - b[1] || a[2] - b[2]).map(([, w]) => w);
}
