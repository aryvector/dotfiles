import QtQuick

// The ground of a panel or of the bar: paper with grain. `ink`: black in both looks, with c.onGround on it.
Item {
    id: root
    required property var c
    property bool ink: false
    property int seed: 3
    property real off: 2
    Sheet { anchors.fill: parent; seed: root.seed; off: root.off; keep: true; fill: root.ink ? root.c.ground : root.c.bg }
    Grain { anchors.fill: parent; much: root.c.steps && !root.ink ? 0.22 : 0.4 }
}
