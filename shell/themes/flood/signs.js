.pragma library
// The small signs, 24 by 24, drawn with one line.
const all = {
    vol: "M3 9h4l6-5v16l-6-5H3zM16 8q3 4 0 8M19 5q5 7 0 14", mute: "M3 9h4l6-5v16l-6-5H3zM17 9l5 6M22 9l-5 6", mic: "M9 5a3 3 0 0 1 6 0v6a3 3 0 0 1-6 0zM5 11q0 7 7 7t7-7M12 18v4",
    light: "M12 8a4 4 0 1 0 .1 0M12 2v2M12 20v2M2 12h2M20 12h2M5 5l1.500 1.500M17.500 17.500L19 19M5 19l1.500-1.500M17.500 6.500L19 5",
    net: "M3 9q9-8 18 0M6.500 13q5.500-5 11 0M10 17q2-2 4 0", wire: "M9 3h6v6H9zM12 9v5M5 20v-6h14v6M3 20h4M17 20h4", bt: "M7 8l10 8-5 4V4l5 4-10 8",
    bell: "M5 17h14l-2-3V10a5 5 0 0 0-10 0v4zM10 20h4", moon: "M18 15A8 8 0 1 1 10 4a7 7 0 0 0 8 11z", eye: "M2 12q10-11 20 0-10 11-20 0zM12 9a3 3 0 1 0 .1 0",
    lock: "M6 11h12v9H6zM8 11V8a4 4 0 0 1 8 0v3", find: "M10 4a6 6 0 1 0 .1 0M15 15l6 6", shield: "M12 3l8 3v6q0 6-8 9-8-3-8-9V6z", off: "M12 3v8M7 6a8 8 0 1 0 10 0", again: "M19 12a7 7 0 1 1-2-5M18 2v6h-6", out: "M10 4H4v16h6M9 12h12M17 8l4 4-4 4",
    file: "M5 3h9l5 5v13H5zM14 3v5h5", folder: "M3 6h7l2 3h9v11H3z", film: "M3 5h18v14H3zM8 5v14M16 5v14", tape: "M3 6h18v12H3zM8 12a2 2 0 1 0 .1 0M16 12a2 2 0 1 0 .1 0", pic: "M3 5h18v14H3zM5 17l5-6 4 4 2-2 4 4",
    prev: "M18 5L8 12l10 7zM6 5v14", next: "M6 5l10 7-10 7zM18 5v14", pause: "M7 5h3v14H7zM14 5h3v14h-3z", play: "M7 4l13 8-13 8z",
    tick: "M4 13l5 6L20 5", x: "M5 5l14 14M19 5L5 19", plus: "M12 4v16M4 12h16", minus: "M4 12h16", left: "M15 5l-7 7 7 7", right: "M9 5l7 7-7 7", up: "M5 15l7-7 7 7", down: "M5 9l7 7 7-7",
    float: "M3 8h12v12H3zM8 8V4h13v13h-6", max: "M4 4h16v16H4zM4 8h16", bin: "M4 7h16M9 7V4h6v3M6 7l1 14h10l1-14M10 11v6M14 11v6", clock: "M12 3a9 9 0 1 0 .1 0M12 7v5l4 3", day: "M4 5h16v16H4zM4 10h16M8 2v5M16 2v5",
    chip: "M7 7h10v10H7zM10 3v4M14 3v4M10 17v4M14 17v4M3 10h4M3 14h4M17 10h4M17 14h4", disk: "M4 6q8-5 16 0v12q-8 5-16 0zM4 6q8 5 16 0M4 12q8 5 16 0", heat: "M12 3q6 6 6 11a6 6 0 0 1-12 0q0-3 3-5 0 3 2 3 2-3 1-9z", power: "M3 8h15v9H3zM18 11h3v3h-3z", bolt: "M13 2L5 14h6l-1 8 9-13h-6z",
    gear: "M12 8a4 4 0 1 0 .1 0M12 2v4M12 18v4M2 12h4M18 12h4M5 5l3 3M16 16l3 3M5 19l3-3M16 8l3-3", rec: "M12 5a7 7 0 1 0 .1 0M12 9a3 3 0 1 0 .1 0", cam: "M3 7h5l2-3h4l2 3h5v13H3zM12 10a4 4 0 1 0 .1 0", note: "M9 18a3 3 0 1 1-.1-2zM9 17V4l10-2v12M19 15a3 3 0 1 1-.1-2z", mail: "M3 5h18v14H3zM3 6l9 8 9-8", drop: "M12 3q7 8 7 12a7 7 0 0 1-14 0q0-4 7-12z", wind: "M3 9h12a3 3 0 1 0-3-3M3 14h16a3 3 0 1 1-3 3M3 19h8", cloud: "M7 18a5 5 0 1 1 1-9 6 6 0 0 1 11 3 3 3 0 0 1 0 6z", sun: "M12 7a5 5 0 1 0 .1 0M12 1v3M12 20v3M1 12h3M20 12h3M4 4l2 2M18 18l2 2M4 20l2-2M18 6l2-2", snow: "M12 2v20M3 7l18 10M21 7L3 17", user: "M12 4a4 4 0 1 0 .1 0M4 21q0-8 8-8t8 8",
    code: "M8 6l-6 6 6 6M16 6l6 6-6 6", globe: "M12 3a9 9 0 1 0 .1 0M3 12h18M12 3q-8 9 0 18M12 3q8 9 0 18", sum: "M5 9h14M5 15h14", pin: "M8 3h8M9 3v7l-4 5h14l-4-5V3M12 15v7", clip: "M7 5H5v16h14V5h-2M9 3h6v4H9z",
    pad: "M8 7h8q5 0 6 9 0 3-3 2l-3-3H8l-3 3q-3 1-3-2 1-9 6-9zM8 9v4M6 11h4M16 11h.1", key: "M8 8a4 4 0 1 0 .1 0M12 12h10v5M18 12v4", face: "M12 3a9 9 0 1 0 .1 0M8 9v2M16 9v2M7 14q5 5 10 0", cup: "M4 8h13v7q0 5-6 5t-7-5zM17 10h4v5h-4M8 2v3M12 2v3", phones: "M4 14v-2a8 8 0 0 1 16 0v2M4 14h4v6H4zM16 14h4v6h-4z",
    net1: "M10 17q2-2 4 0", net2: "M6.500 13q5.500-5 11 0M10 17q2-2 4 0", offline: "M3 9q9-8 18 0M6.500 13q5.500-5 11 0M10 17q2-2 4 0M4 21L20 3", quiet: "M5 17h14l-2-3V10a5 5 0 0 0-10 0v4zM10 20h4M3 21L21 3",
};
function has(name) { return name in all }
