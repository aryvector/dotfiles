.pragma library
// The colours for dark or light and the fonts in one object, which every piece of this theme gets as `s`.
// `theme` is `t` itself, for a shared piece. `tile` and `lamp`: what stands on a black tile is black and chartreuse in the light look too.
function of(t, light) {
    return Object.assign({ theme: t, tile: "#000000", paper: t.dark.fg, lamp: t.dark.acc, light }, t.dark, light ? t.light : {}, t.fonts, { icons: t.icons });
}
