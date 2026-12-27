.pragma library
// The colours for dark or light and the fonts in one object, which every piece of this theme gets as `s`.
function of(t, light) {
    return Object.assign({ black: t.dark.bg, white: t.dark.fg, paper: t.light.bg, sheet: light ? t.light.card : t.dark.fg, panel: light ? t.light.card : "#111111" }, t.dark, light ? t.light : {}, t.fonts, { icons: t.icons, hush: light ? "#5f5e59" : "#a3a19a" });
}
