import QtQuick
import qs.core

// How one theme does one part: a picture of it, its name and a few words. Small: the picture alone.
Item {
    id: root
    required property var modelData     // the theme, or nobody
    property string part
    property bool on
    property bool own
    property bool small
    readonly property var shown: on ? Switch.shown(modelData, part) : modelData     // the kind that is chosen
    readonly property bool has: !!modelData && Switch.gives(modelData, part)
    readonly property real tall: small ? 60 : 148
    width: small ? 280 : 264; height: small ? 60 : 300

    TapHandler { enabled: root.has && !root.small; onTapped: Switch.tap(root.part, root.modelData.id) }
    Rectangle {
        id: frame
        y: root.small ? 0 : 26
        width: root.small ? 280 : 264; height: root.tall
        color: root.has ? Switch.colours(root.modelData).bg : "#0e0e0e"
        border { width: root.small ? 0 : 1; color: "#2a2a2a" }
        opacity: root.on || root.small ? 1 : 0.62
        clip: true
        Piece { anchors { fill: parent; margins: root.small ? 6 : 12 } modelData: root.shown; part: root.part; small: root.small }
        Mono { visible: !root.has; anchors.centerIn: parent; text: root.modelData?.status === "coming" ? "coming" : "has none" }
    }
    Rectangle { visible: root.on && !root.small; anchors { fill: frame; margins: -4 } color: "transparent"; border { width: 4; color: "#c6ff00" } }

    Item {
        visible: !root.small && !!root.modelData
        anchors { top: frame.bottom; topMargin: 8 }
        width: 264
        Mono { id: called; width: 264 - what.width - 8; elide: Text.ElideRight; font.pixelSize: 14; color: root.on ? "#e8e6df" : "#8a8a8a"; text: root.modelData ? Switch.number(root.modelData) + " " + root.modelData.name : "" }
        Mono { id: what; anchors.right: parent.right; font.pixelSize: 14; color: root.on ? "#c6ff00" : "#8a8a8a"; text: root.on ? Switch.which(root.shown, root.part) || "chosen" : root.own && root.has ? "its own" : root.has ? root.modelData.parts[root.part][0] : "" }
        Mono { y: 27; width: 264; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight; font.pixelSize: 14; lineHeightMode: Text.FixedHeight; lineHeight: 20; color: root.on ? "#e8e6df" : "#8a8a8a"; text: root.has ? root.shown.parts[root.part][1] : "" }
    }
}
