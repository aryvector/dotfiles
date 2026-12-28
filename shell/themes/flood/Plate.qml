import QtQuick

// A piece of paper that can be pressed: chosen while it is `on`, lighter under the pointer (`hot`).
Sheet {
    required property var c
    property bool on: false
    property bool hot: false
    property bool main: false         // the one that Enter means
    off: 1.4
    seed: Math.round(width) % 97
    fill: main ? c.tab : on ? c.lit : hot ? c.ghost : c.card
    ink: main ? c.ink : on ? c.lit : hot ? c.acc : c.line
    thick: 4
}
