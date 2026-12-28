.pragma library
// The shapes of inari: what a blade leaves of a sheet. Paths for PathSvg.
const n = v => (Math.round(v * 10) / 10);
// A piece of a sheet: the upper right and the lower left corner are off. `i`: that much smaller on every side.
function piece(x, y, x2, y2, k, i = 0) {
    x += i; y += i; x2 -= i; y2 -= i; k = Math.max(0, k - i * 0.586);
    return `M${n(x)} ${n(y)}H${n(x2 - k)}L${n(x2)} ${n(y + k)}V${n(y2)}H${n(x + k)}L${n(x)} ${n(y2 - k)}Z`;
}
function sheet(w, h, k) { return piece(0, 0, w, h, Math.min(k, h * 0.34, w * 0.3)) }
function frame(w, h, k, thick) { k = Math.min(k, h * 0.34, w * 0.3); return piece(0, 0, w, h, k) + piece(0, 0, w, h, k, thick) }
// All four corners off, as Hyprland cuts a window.
function eight(x, y, x2, y2, k) { return `M${n(x + k)} ${n(y)}H${n(x2 - k)}L${n(x2)} ${n(y + k)}V${n(y2 - k)}L${n(x2 - k)} ${n(y2)}H${n(x + k)}L${n(x)} ${n(y2 - k)}V${n(y + k)}Z` }
// The two that fell off, beside it.
function corner(x2, y, k) { return `M${n(x2 - k + 9)} ${n(y - 5)}H${n(x2 + 5)}V${n(y + k - 9)}Z` }
function lower(x, y2, k) { return `M${n(x - 5)} ${n(y2 - k + 9)}V${n(y2 + 5)}H${n(x + k - 9)}Z` }
// A slanted plate; its upper edge stands `k` to the right.
function slab(w, h, k) { return `M${n(k)} 0H${n(w)}L${n(w - k)} ${n(h)}H0Z` }
// A cut, from 0 to `w` along a line: thickest in the middle.
function slash(w, t) { return `M0 0L${n(w / 2)} ${n(-t / 2)}L${n(w)} 0L${n(w / 2)} ${n(t / 2)}Z` }
function spike(l, w) { return `M${-l} 0L0 ${-w}L${l} 0L0 ${w}Z` }
function star(r) { return spike(r * 1.9, Math.max(1.4, r * 0.09)) + `M0 ${-r}L${n(Math.max(1.4, r * 0.09))} 0L0 ${r}L${n(-Math.max(1.4, r * 0.09))} 0Z` + `M${n(-r * 0.28)} ${n(-r * 0.28)}L${n(r * 0.06)} ${n(-r * 0.06)}L${n(r * 0.28)} ${n(r * 0.28)}L${n(-r * 0.06)} ${n(r * 0.06)}ZM${n(r * 0.28)} ${n(-r * 0.28)}L${n(r * 0.06)} ${n(r * 0.06)}L${n(-r * 0.28)} ${n(r * 0.28)}L${n(-r * 0.06)} ${n(-r * 0.06)}Z` }
function leaf() { return "M0 -30C14 -16 15 8 0 30C-15 8 -14 -16 0 -30Z" }
function chance(seed) { let s = 7 + Math.abs(Math.floor(seed)) % 2147483600; const next = () => { s = (s * 16807) % 2147483647; return s / 2147483647 }; for (let i = 0; i < 4; i++) next(); return next }
// Sparks that fly off along a cut from 0 to `w`: every other one for the second colour.
function sparks(w, many, wide, seed, second) {
    const rnd = chance(seed); let path = "";
    for (let i = 0; i < many; i++) { const x = rnd() * w, d = (rnd() - 0.5) * wide * rnd(), l = 8 + rnd() * 34, t = 0.8 + rnd() * 1.5, up = -l * d / 300; if ((rnd() > 0.6) === !!second) path += `M${n(x)} ${n(d - t)}L${n(x + l)} ${n(d + up)}L${n(x)} ${n(d + t)}Z` }
    return path;
}
// Pixel leaves on the ground, in squares of 3: two colours.
function leaves(w, many, high, seed, second) {
    const rnd = chance(seed), g = v => Math.round(v / 3) * 3; let path = "";
    const box = (x, y, a) => `M${x} ${y}h${a}v3h${-a}Z`;
    for (let i = 0; i < many; i++) { const x = g(rnd() * w), y = -3 - g(rnd() * rnd() * high); if ((rnd() > 0.5) === !!second) path += box(x, y, 6) + box(x + 3, y - 3, 6) }
    return path;
}
// The mask of the fox, 200 by 222: [colour, path] from the lowest layer up. One half, the right one; the other is its mirror image.
const fox = [["#fbf4ea", "M0 64L24 54L40 40L82 -14L94 58L100 98L78 126L92 134L62 154L26 188L0 206Z"], ["#cdbcb8", "M0 206L26 188L62 154L92 134L78 126L60 142L22 172L0 184Z"], ["#d8182a", "M54 46L78 10L84 66L66 60ZM0 66L11 90L0 112ZM15 80L30 96L18 104ZM98 108L62 130L70 133ZM84 132L46 146L54 150Z"], ["#14080a", "M14 122L74 86L92 80L82 100L60 118L32 128ZM0 176L15 171L8 187L0 192Z"], ["#ff2a34", "M38 118L70 96L76 98L58 113Z"]];
