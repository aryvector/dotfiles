import QtQuick

// The small signs that are no program: sound, bluetooth, the power, the sky. Brush strokes in one ink.
Image {
    id: root
    required property string name       // one of `strokes`
    property color ink
    property color ground               // what a cloud in front hides the sun with
    property int size: 20
    readonly property string cloud: "M8 21h16a5.5 5.5 0 0 0 .6-11a8 8 0 0 0-15.2-1.2A6.2 6.2 0 0 0 8 21z"
    readonly property var strokes: {
        const i = `%23${String(ink).slice(-6)}`, g = `%23${String(ground).slice(-6)}`;
        const line = (d, w = 2.6) => `<path d='${d}' fill='none' stroke='${i}' stroke-width='${w}'/>`, solid = d => `<path d='${d}' fill='${i}'/>`;
        const over = (y = 0, fill = g) => `<path transform='translate(0 ${y})' d='${cloud}' fill='${fill}' stroke='${i}' stroke-width='2.6'/>`, speaker = solid("M2 12h6l8-7v22l-8-7H2z");
        return {
            sound0: speaker, sound1: speaker + line("M20 12q3 4 0 8"), sound2: speaker + line("M20 12q3 4 0 8M24 8q6 8 0 16"), mute: speaker + line("M20 12l9 9M29 12l-9 9"),
            bluetooth: line("M9 10l14 12-7 7V3l7 7L9 22", 2.4), bolt: solid("M19 2L6 18h8l-3 12 15-18h-9z"),
            sun: `<circle cx='16' cy='16' r='6.5' fill='${i}'/>` + line("M16 2v5M16 25v5M2 16h5M25 16h5M6 6l3.5 3.5M22.5 22.5L26 26M26 6l-3.5 3.5M9.500 22.5L6 26"), moon: solid("M20 3A13.500 13.500 0 1 0 29 21A11.500 11.500 0 0 1 20 3z"),
            part: `<circle cx='22' cy='9' r='6' fill='${i}'/>` + over(5), cloud: over(4), overcast: over(4, i), fog: line("M4 9h20M8 16h21M3 23h18", 3),
            rain: over(-1) + line("M10 24l-3 7M17 24l-3 7M24 24l-3 7"), snow: over(-1) + line("M8 25v5M16 25v5M24 25v5", 4), thunder: over(-1, i) + solid("M18 19l-7 8h5l-2 5 8-8h-5l3-5z")
        };
    }
    width: size; height: size
    sourceSize: Qt.size(size, size)
    source: `data:image/svg+xml,<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 32 32'>${strokes[name] ?? ""}</svg>`
}
