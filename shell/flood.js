.pragma library
// A theme whose colours come from the picture that hangs: its theme.json has `floods` (sets of colours) and `pictures` says
// which set each picture is. `dark` and `light` of what comes back are those of that picture, `hung` what is told of its files.
// Plain code, because the lock screen uses it too.
function dress(t, name) {
    if (!t || !t.floods) return t;
    const told = t.pictures ?? {}, first = name && told[name] ? name : t.picture, pair = first.replace(/(\.\w+)$/, "-light$1");
    const one = look => {
        const file = look === "light" && told[pair] ? pair : first, about = told[file] ?? {}, set = t.floods[about.flood] ?? Object.values(t.floods)[0];
        return { colours: Object.assign({}, t[look], set[look], set.words[about.words ?? "pale"]), hung: Object.assign({ file: file }, about) };
    };
    const dark = one("dark"), light = one("light");
    return Object.assign({}, t, { dark: dark.colours, light: light.colours, hung: { dark: dark.hung, light: light.hung } });
}
