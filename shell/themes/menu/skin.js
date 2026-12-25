.pragma library
// The theme with the colours of the look under `now`, for every piece as `t`. `black` is what stands on chartreuse in both.
function of(t, light) {
    return Object.assign({}, t, { now: Object.assign({}, t.dark, light ? t.light : {}, light ? { line: "#cfcabb" } : {}, { black: t.dark.bg, white: t.dark.fg, full: light ? t.dark.deep : t.dark.acc }) });
}
