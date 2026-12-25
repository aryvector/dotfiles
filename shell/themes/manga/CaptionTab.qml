import QtQuick
import qs.services

// The tab on top of a panel: the letter that brings you there from Super+Tab, the app and its title.
Row {
    id: root
    required property var s
    required property var w
    property string letter
    property bool front: false
    property real most: 600        // no wider than this
    readonly property color edge: front ? s.fg : s.rest
    height: 30

    Rectangle {
        visible: root.letter
        width: 40; height: parent.height
        color: root.front ? root.s.acc : root.edge
        border { width: 3; color: root.edge }
        Dela { anchors.centerIn: parent; s: root.s; color: root.front ? root.s.black : root.s.bg; font.pixelSize: 19; text: root.letter }
    }
    Rectangle {
        width: Math.min(name.implicitWidth + 24, root.most - (root.letter ? 40 : 0))
        height: parent.height
        color: root.s.bg
        border { width: 3; color: root.edge }
        Mono {
            id: name
            x: 12
            width: parent.width - 24
            height: parent.height
            verticalAlignment: Text.AlignVCenter
            s: root.s
            color: root.front ? root.s.fg : root.s.muted
            font { pixelSize: 15; bold: true }
            text: [Apps.of(root.w).name, root.w.title].filter((part, i, all) => part && (!i || part.toLowerCase() !== all[0].toLowerCase())).join(" · ").replace(/\s+/g, " ")
        }
    }
}
