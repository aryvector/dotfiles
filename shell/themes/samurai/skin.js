.pragma library
// The colours for dark or light and the fonts in one object, which every piece of this theme gets as `s`. The same object each time,
// so that nothing is drawn again without need.
const made = {};
function of(t, light) {
    const key = t.icons + light;
    return made[key] ?? (made[key] = Object.assign({ theme: t, light }, t.dark, light ? t.light : {}, t.fonts, { icons: t.icons }));
}
