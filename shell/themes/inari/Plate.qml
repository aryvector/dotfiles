import QtQuick

// A slanted plate that can be pressed: red while it is `on`, lighter under the pointer (`hot`).
Slab {
    required property var c
    property bool on: false
    property bool hot: false
    property bool main: false         // the one that Enter means
    lit: main
    fill: main || on ? c.lit : hot ? c.ghost : c.card
    ink: main || on ? c.lit : hot ? c.acc : c.line
    thick: 2
}
