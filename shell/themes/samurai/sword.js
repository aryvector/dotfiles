.pragma library
.import "kit.js" as K
// The sword, and the number it cuts. Every part lies on one circle, so that drawing the scabbard is a turn round its centre.
const C = K.C, HOT = K.HOT, STEEL = { w: "#ffffff", a: "#e6edf2", b: "#a9bccb", c: "#6d8698", d: "#3c4f5e" };

// A circle through the guard at x, y. s runs along the sword from the guard, r away from the centre, which is up.
function arc(x, y, deg, R) {
    const a = deg * Math.PI / 180, cx = x - R * Math.sin(a), cy = y + R * Math.cos(a), pt = (s, r) => [cx + (R + r) * Math.sin(a + s / R), cy - (R + r) * Math.cos(a + s / R)];
    const seg = (from, to, r) => { const n = Math.max(2, Math.ceil(Math.abs(to - from) / 12)); return Array.from({ length: n + 1 }, (_, i) => pt(from + (to - from) * i / n, r)) };
    return { pt, seg, cx, cy, R, turn: s => a + s / R };
}
function band(c, A, a, b, r0, r1, fill, ink, w) { K.poly(c, [...A.seg(a, b, r1), ...A.seg(b, a, r0)], fill, ink, w) }
function free(c, A, pts, fill, ink, w) { K.poly(c, pts.map(p => A.pt(...p)), fill, ink, w) }
function streak(c, A, a, b, r, t, fill) { K.poly(c, [A.pt(a, r), ...A.seg(a + (b - a) * .12, b - (b - a) * .3, r + t / 2), A.pt(b, r), ...A.seg(b - (b - a) * .12, a + (b - a) * .3, r - t / 2)], fill) }
function at(c, A, s, r, draw) { c.save(); c.translate(...A.pt(s, r)); c.rotate(A.turn(s)); draw(); c.restore() }

function steel(c, A, L, v) {
    const e = 16, b = -14, hot = v > 100, h = hot ? L * Math.min(1, (v - 100) / 50) : 0;
    const out = [...A.seg(0, L - 46, e), A.pt(L - 32, e - 2), A.pt(L - 18, e - 8), A.pt(L - 7, e - 17), A.pt(L, b + 1), ...A.seg(L - 3, 0, b)];
    const temper = (d, to) => Array.from({ length: Math.ceil(to / 5) + 1 }, (_, i) => { const q = i * 5; return A.pt(q, e - 9.5 - d + 3 * Math.sin(i * .86) + 1.9 * Math.sin(i * 2.1 + 1) + 1.2 * Math.sin(i * .31)) });
    K.poly(c, out, C.black, C.black, 11);
    K.within(c, out, () => {
        K.poly(c, out, STEEL.b);
        band(c, A, 0, L, b, -4, STEEL.c); band(c, A, 0, L - 58, -11, -7.5, "#1d2a33"); band(c, A, 0, L - 62, -7.5, -6.5, STEEL.b);      // back and groove
        for (const [q, w] of [[34, 26], [150, 54], [262, 20], [330, 30]]) free(c, A, [[q, b], [q + w, b], [q + w + 9, -4], [q + 9, -4]], STEEL.d);
        for (const [q, w] of [[14, 40], [96, 22], [208, 64], [312, 18]]) free(c, A, [[q, -4], [q + w, -4], [q + w + 16, e], [q + 16, e]], STEEL.c);
        K.poly(c, [...temper(2.6, L), ...A.seg(L, 0, e + 3)], STEEL.a); K.poly(c, [...temper(0, L), ...A.seg(L, 0, e + 3)], STEEL.w); K.line(c, temper(0, L), STEEL.c, 1.5);      // the temper line
        band(c, A, 0, L, -4.8, -3, STEEL.w); free(c, A, [[L - 46, e], [L - 42, -4], [L - 39, -4], [L - 43, e]], STEEL.d); free(c, A, [[L - 40, -4], [L, b], [L - 8, b], [L - 36, b]], STEEL.d);
        free(c, A, [[176, b], [186, b], [212, e], [202, e]], STEEL.w); free(c, A, [[190, b], [193, b], [219, e], [216, e]], STEEL.w);
        if (!hot) return;
        band(c, A, 0, h, b, e + 2, "#ff8a1f"); band(c, A, 0, h, b, -5, "#d23a10"); band(c, A, 0, h, -5, -2, HOT.b); K.poly(c, [...temper(-1, h - 5), ...A.seg(h, 0, e + 3)], HOT.c);
        free(c, A, [[h - 6, b], [h + 8, b], [h + 20, e + 2], [h + 2, e + 2]], STEEL.w);
    });
    if (!hot) streak(c, A, 18, L - 64, e + .8, 2.6, STEEL.w);
}
function fire(c, A, L, v, k) {
    const h = L * Math.min(1, (v - 100) / 50), n = Math.max(1, Math.round((h - 26) / 27)), w = 17;
    for (const [z, fill, d] of [[1.3, C.black, 0], [1, C.red, 0], [.68, HOT.a, -1], [.34, HOT.c, -3]]) for (let i = 0; i < n; i++) {
        const q = 34 + i * 27, up = [56, 34, 48, 28, 62, 40, 52][i % 7] * k, to = (a, b, d) => c.bezierCurveTo(...A.pt(...a), ...A.pt(...b), ...A.pt(...d));
        c.beginPath(); c.moveTo(...A.pt(q - w * z, 12 + d));
        to([q - w * z, 14 + up * .4 * z], [q - w * 1.5 * z, 14 + up * .55 * z], [q - w * 1.7 * z, 14 + up * z]);
        to([q - w * .3 * z, 14 + up * .75 * z], [q + w * .9 * z, 14 + up * .4 * z], [q + w * z, 12 + d]);
        c.closePath(); c.fillStyle = fill; c.fill();
    }
}
function scabbard(c, A, M, L) {
    const r = 21, E = M + L + 18, gold = C.gold, dark = C.gold2;
    band(c, A, M, E, -r, r, C.black, C.black, 11); band(c, A, M, E, -r, r, "#161314"); band(c, A, M, E, -r, -15, "#0c4d54"); band(c, A, M, E, -15, -12.5, "#1fa7a3"); band(c, A, M, E, r - 3, r, "#5d585b");
    streak(c, A, M + 112, M + 262, 10, 8, "#fbfaf8"); streak(c, A, M + 270, M + 306, 10, 6, "#fbfaf8"); streak(c, A, M + 314, E - 30, 9.5, 6, "#d5d2d8"); streak(c, A, M + 130, E - 60, 3, 2.6, "#6a6568");
    free(c, A, [[M + 126, -12], [M + 176, -12], [M + 160, -3], [M + 140, -3]], "#7d1a0c"); free(c, A, [[M + 250, -12], [M + 280, -12], [M + 270, -5], [M + 258, -5]], "#7d1a0c");
    // the mouth: a gold ring on horn
    band(c, A, M, M + 24, -r - 4, r + 4, C.black, C.black, 10); band(c, A, M, M + 24, -r - 4, r + 4, "#3b3638"); band(c, A, M + 3, M + 24, 9, 16, "#a7a2a6"); band(c, A, M, M + 9, -r - 4, r + 4, gold); band(c, A, M, M + 9, -r - 4, -5, dark);
    band(c, A, M, M + 9, 11, 19, "#fff0c4"); band(c, A, M + 20, M + 24, -r - 4, r + 4, dark);
    // the cord round it, seven turns, and the knob it goes through
    free(c, A, [[M + 62, r], [M + 66, r + 11], [M + 88, r + 11], [M + 92, r]], "#59545a", C.black, 8); free(c, A, [[M + 62, r], [M + 66, r + 11], [M + 88, r + 11], [M + 92, r]], "#59545a"); free(c, A, [[M + 67, r + 6], [M + 69, r + 10], [M + 86, r + 10], [M + 86, r + 6]], "#d5d2d8");
    for (let i = 0; i < 7; i++) {
        const a = M + 38 + i * 10;
        free(c, A, [[a, -r - 4], [a + 9.5, -r - 4], [a + 15, r + 4], [a + 5.5, r + 4]], i % 2 ? "#b8260f" : C.red2, "#2a0502", 2.2); free(c, A, [[a + 3, -8], [a + 6, -8], [a + 13, r + 2], [a + 8, r + 2]], C.red); free(c, A, [[a + 7.5, 8], [a + 10, 8], [a + 12, 17], [a + 9.5, 17]], "#ffb39a");
    }
    band(c, A, E - 34, E, -r - 3, r + 3, C.black, C.black, 10); band(c, A, E - 34, E, -r - 3, r + 3, "#3b3638"); band(c, A, E - 34, E - 27, -r - 3, r + 3, gold); band(c, A, E - 34, E - 27, -r - 3, -5, dark); band(c, A, E - 24, E - 3, 8, 15, "#d5d2d8"); band(c, A, E - 27, E, -r - 3, -10, "#1d1a1b");
}
function hilt(c, A) {
    const h0 = -152, h1 = -16, r = 16;
    band(c, A, h0, h1, -r, r, C.black, C.black, 11); band(c, A, h0, h1, -r, r, "#efe9e2"); band(c, A, h0, h1, -r, -8, "#b9b0ab");
    K.within(c, [...A.seg(h0, h1, r), ...A.seg(h1, h0, -r)], () => {
        const one = (a, up, w, fill, ink) => free(c, A, up ? [[a + 26 - w, -r], [a + 26 + w, -r], [a + w, r], [a - w, r]] : [[a - w, -r], [a + w, -r], [a + 26 + w, r], [a + 26 - w, r]], fill, ink, 2.6);
        for (let i = -1; i < 6; i++) { const a = h0 + 8 + i * 26; one(a, false, 8, "#a81f0b", C.black); one(a, false, 2, "#d9361b"); one(a, true, 8, C.red, C.black); one(a, true, 2, "#ffa288") }
        K.faint(c, .45, () => band(c, A, h0, h1, -r, -11, C.black));
    });
    at(c, A, -86, 1, () => { K.poly(c, [[-15, 2], [-6, -6], [9, -5], [16, 0], [7, 6], [-8, 6]], C.gold, C.black, 5, true); K.poly(c, [[-11, 1], [-5, -4], [7, -3.5], [0, 0]], "#fff0c4") });
    const cap = [[h0 - 9, -r - 1], [h0 - 12, 0], [h0 - 9, r + 1], [h0 + 13, r + 4], [h0 + 13, -r - 4]];
    free(c, A, cap, C.black, C.black, 10); free(c, A, cap, "#3b3638"); free(c, A, [[h0 - 8, 6], [h0 - 7, 13], [h0 + 6, 15], [h0 + 6, 8]], "#d5d2d8"); band(c, A, h0 + 7, h0 + 13, -r - 4, r + 4, C.gold); band(c, A, h0 + 7, h0 + 13, -r - 4, -4, C.gold2);
    band(c, A, h1 - 10, h1, -r - 3, r + 3, C.black, C.black, 8); band(c, A, h1 - 10, h1, -r - 3, r + 3, C.gold); band(c, A, h1 - 10, h1, -r - 3, -4, C.gold2); band(c, A, h1 - 10, h1, 8, 14, "#fff0c4");
    // the guard, a little turned to us
    at(c, A, -8, 0, () => {
        const ring = (x, rx, ry, fill, ink) => { c.beginPath(); c.ellipse(x - rx, -ry, 2 * rx, 2 * ry); K.finish(c, fill, ink, ink === C.black && rx > 10 ? 9 : 3) };
        ring(-5, 17, 47, C.black, C.black); ring(5, 17, 47, C.black, C.black); ring(-5, 17, 47, C.gold2); ring(5, 17, 47, C.gold);
        K.path(c, "M-3 -44A17 47 0 0 0 -11 -8L-6 -8A13 40 0 0 1 2 -39Z", "#fff0c4"); ring(5.5, 12.5, 40, C.black); ring(6, 11.5, 38, "#454043");
        K.path(c, "M6 -38A11.5 38 0 0 1 17.5 0L6 0Z", "#2a2728"); K.path(c, "M-4 12A11.5 38 0 0 0 5 37L8 28A8 28 0 0 1 1 10Z", "#77727a");
        K.poly(c, [[3, -32], [9, -32], [11, -20], [2, -20]], C.black); K.poly(c, [[3, 32], [9, 32], [11, 20], [2, 20]], C.black); ring(8, 6.5, 20, C.gold, C.black);
    });
}
function collar(c, A) { band(c, A, 0, 22, -17, 18, C.black, C.black, 6); band(c, A, 0, 22, -17, 18, C.gold); band(c, A, 0, 22, -17, -4, C.gold2); band(c, A, 2, 20, 9, 14, "#fff0c4"); free(c, A, [[8, -4], [11, -4], [15, 18], [12, 18]], C.gold2) }
// Shut: the cord goes round the guard and is knotted on the scabbard.
function tie(c, A) {
    const p = A.pt, k = p(74, 0), run = (a, b, d, t) => K.cord(c, a, [(a[0] + b[0]) / 2, (a[1] + b[1]) / 2 + d], b, t);
    run(p(-10, 45), p(70, 6), -4, 14); run(p(-10, -45), p(70, -6), 4, 14); run(p(-4, 30), p(70, -8), 0, 14);
    K.cord(c, k, p(118, 34), p(96, 36), 12); K.cord(c, p(96, 36), p(70, 34), k, 12); K.cord(c, k, p(50, -24), p(60, -56), 12); K.cord(c, k, p(108, -18), p(104, -52), 12);
    for (const t of [p(60, -56), p(104, -52)]) { K.poly(c, [[t[0] - 7, t[1] - 3], [t[0] + 7, t[1] - 3], [t[0] + 10, t[1] + 16], [t[0] + 3, t[1] + 13], [t[0] - 2, t[1] + 17], [t[0] - 9, t[1] + 14]], C.gold, C.black, 6, true); K.poly(c, [[t[0] - 7, t[1] - 3], [t[0] + 7, t[1] - 3], [t[0] + 7, t[1] + 2], [t[0] - 8, t[1] + 2]], C.gold2) }
    at(c, A, 74, 0, () => { K.poly(c, [[-16, -14], [12, -17], [18, 11], [-12, 16]], C.red2, C.black, 8, true); K.poly(c, [[-16, -14], [12, -17], [15, -3], [-14, 1]], C.red); K.poly(c, [[-11, -10], [7, -13], [8, -9], [-10, -6]], "#ffb39a"); K.poly(c, [[-3, -15], [1, -15.5], [5, 13], [1, 14]], "#7d1a0c") });
}
// The whole sword. L: the length that shows 100. bare: without a scabbard.
function sword(c, A, L, v, muted, bare) {
    const level = muted ? 0 : Math.min(v, 100) / 100, M = 2 + L * level;
    hilt(c, A);
    if (level) { steel(c, A, L, v); if (M > 26) collar(c, A) }
    if (!bare) scabbard(c, A, M, L);
    if (muted) tie(c, A);
    if (!bare && level && level < 1) at(c, A, M, 20, () => K.poly(c, [[0, -26], [3.5, -4], [20, 0], [3.5, 4], [0, 17], [-3.5, 4], [-26, 0], [-3.5, -4]], C.white, C.black, 5, true));
}

// The number, cut along the sword: the halves slide on the same circle, further apart the louder it is.
function number(c, A, v, right, y, h, muted, light) {
    const hot = v > 100 && !muted, w = K.glyphs(v, 0, 0, h, 1.12, 9).w, x = right - w, g = K.glyphs(v, x, y, h, 1.12, 9).all, slip = 8 + 14 * (muted ? 0 : Math.min(v, 100) / 100);
    const f = muted ? light ? ["#9d9597", "#847c7f", "#c9c2c3", "#5e5759"] : ["#8d8788", "#736d6f", "#bdb7b8", "#3d393a"] : hot ? [HOT.a, "#ff8a1f", HOT.c, "#a83c08"] : [C.red, "#dd3a20", "#ffa288", C.red3];
    K.start(5);
    const marks = Array.from({ length: 8 }, () => { const X = x + K.chance() * w, Y = y + K.chance() * h; return [X, Y, X + 50 + K.chance() * 90, Y - 34 - K.chance() * 60, 6 + K.chance() * 18] });
    const n = A.turn(x + w / 2 - A.pt(0, 0)[0]);
    for (const [k, d, slide] of [[-1, 25, slip * .5], [1, 27, -slip]]) {
        c.save();
        c.translate(Math.sin(n) * d * k, -Math.cos(n) * d * k); c.translate(A.cx, A.cy); c.rotate(slide / A.R); c.translate(-A.cx, -A.cy);
        c.beginPath(); K.trace(c, [...A.seg(-700, 1300, 0), ...(k > 0 ? [[3000, A.cy - A.R - 900], [-1500, A.cy - A.R - 900]] : [[3000, A.cy], [-1500, A.cy]])]); c.clip();
        K.figures(c, g); K.finish(c, C.black, C.black, 18);
        c.save(); c.translate(5, 5); K.figures(c, g); K.finish(c, f[3], f[3], 3); c.restore();
        K.figures(c, g); K.finish(c, f[0]);
        c.save(); K.figures(c, g); c.clip();
        for (const m of marks) K.blade(c, ...m, 8, f[1]);
        c.translate(1.5, 1.5); K.figures(c, g); K.finish(c, "", f[2], 5); c.translate(-1.5, -1.5);
        if (!muted) { K.faint(c, .6, () => band(c, A, -300, 900, k > 0 ? 0 : -13, k > 0 ? 13 : 0, HOT.a)); band(c, A, -300, 900, k > 0 ? 0 : -7, k > 0 ? 7 : 0, hot ? "#fff" : "#fff3d6") }
        c.restore(); c.restore();
    }
}
