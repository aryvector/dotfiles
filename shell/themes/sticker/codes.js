.pragma library
// A bar code, wide x high: the same seed is the same code. Every third bar or so ends early, as on the labels of this theme.
function code(wide, high, seed, thin) {
    let s = seed % 2147483646 + 1, x = 0, path = "";
    const next = () => (s = s * 16807 % 2147483647) / 2147483647;
    next();
    while (x < wide - 7) {
        const bar = thin ? 2 + 2 * Math.floor(3 * next()) : 3 + 2 * Math.floor(3 * next()), low = !thin && next() < 0.3 ? Math.round(0.8 * high) : high;
        path += `M${x} 0h${bar}v${low}h${-bar}z`;
        x += bar + (thin ? 2 + 2 * Math.floor(3 * next()) : 3 + 2 * Math.floor(2 * next()));
    }
    return path;
}
