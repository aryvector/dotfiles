import QtQuick
import qs.core

// The wallpapers of one theme are the exits of its station: two in a row on the right, the chosen one large.
Item {
    id: root
    readonly property var t: Switch.t
    readonly property var p: Switch.pictures[Switch.pick] ?? Switch.pictures[0]
    readonly property color ground: t.dark.slab ?? t.dark.bg      // behind a cut-out figure
    readonly property int first: 2 * Math.max(0, Math.min(Math.floor(Switch.pick / 2) - 1, Math.ceil(Switch.pictures.length / 2) - 4))

    component Exit: Rectangle {
        property string text
        width: number.width + 16; height: 26
        color: "#c6ff00"
        Sign { id: number; anchors.centerIn: parent; text: parent.text; color: "#0e0e0e"; font.pixelSize: 15 }
    }
    // What of the desktop lies over the picture.
    component Zone: Item {
        property string says
        Rectangle { anchors.fill: parent; color: "#8c0e0e0e" }
        Dashes { width: parent.width; color: "#e8e6df" }
        Dashes { y: parent.height - 1; width: parent.width; color: "#e8e6df" }
        Dashes { width: parent.height; color: "#e8e6df"; rotation: 90; transformOrigin: Item.TopLeft; x: 1 }
        Dashes { width: parent.height; color: "#e8e6df"; rotation: 90; transformOrigin: Item.TopLeft; x: parent.width }
        Rectangle { x: 8; y: 4; width: word.width + 12; height: 22; color: "#0e0e0e"; Mono { id: word; anchors.centerIn: parent; text: parent.parent.says; color: "#e8e6df"; font.pixelSize: 14 } }
    }

    Rectangle {
        id: big
        x: 60; y: 120
        width: 1440; height: 810
        color: root.ground
        border { width: 1; color: "#2a2a2a" }
        Image { anchors { fill: parent; margins: 1 } source: root.p.url; sourceSize.width: 1440; fillMode: Image.PreserveAspectFit; asynchronous: true }
        Zone {
            readonly property var bar: root.t.bar ?? { edge: "top", size: 56 }
            readonly property bool lies: bar.edge === "top" || bar.edge === "bottom"
            readonly property real thick: (bar.high ?? bar.size) * big.height / 1440
            says: "bar"
            x: bar.edge === "right" ? parent.width - thick : 0; y: bar.edge === "bottom" ? parent.height - thick : 0
            width: lies ? parent.width : thick; height: lies ? thick : parent.height
        }
        // What the desktop shows of it, when that is not all: [x, y, width, height as shares, what to say].
        Zone {
            readonly property var zone: root.t.zone ?? [0, 0, 1, 1, ""]
            visible: !!root.t.zone
            says: zone[4]
            x: zone[0] * parent.width; y: zone[1] * parent.height
            width: zone[2] * parent.width; height: zone[3] * parent.height
        }
    }
    Column {
        x: 60; y: 966
        width: 520
        Exit { text: root.p.file ? "出口 A" + (Switch.pick + 1) : "出口" }
        Sign { topPadding: 6; width: 520; text: root.p.name; elide: Text.ElideRight; font { pixelSize: 56; weight: Font.Black } }
        Mono { topPadding: 4; lineHeightMode: Text.FixedHeight; lineHeight: 24; text: root.p.file ? root.p.file + ", from your pictures" : "the theme stands on its own colours" }
    }
    Column {
        visible: !!root.p.before
        x: 640; y: 966
        Mono { text: "// before"; font.pixelSize: 14; bottomPadding: 10 }
        Dashes { width: 360 }
        Item { width: 1; height: 14 }
        Image { width: 320; height: 180; sourceSize.width: 320; fillMode: Image.PreserveAspectCrop; source: root.p.before; asynchronous: true }
        Item { width: 1; height: 12 }
        Cap { keys: ["o"]; says: "hold to see it large" }
    }
    Column {
        x: 1040; y: 966
        width: 460
        Mono { text: "// the rule here"; font.pixelSize: 14; bottomPadding: 10 }
        Dashes { width: 460 }
        Item { width: 1; height: 14 }
        Serif { width: parent.width; wrapMode: Text.Wrap; lineHeightMode: Text.FixedHeight; lineHeight: 26; text: root.t.prints ?? "Its pictures hang as they are." }
        Mono { topPadding: 12; width: parent.width; wrapMode: Text.Wrap; lineHeightMode: Text.FixedHeight; lineHeight: 26; text: root.t.hangs ?? "all of it, behind everything" }
    }

    Repeater {
        model: Switch.pictures
        Item {
            id: exit
            required property var modelData
            required property int index
            readonly property bool on: index === Switch.pick
            visible: index >= root.first && index < root.first + 8
            x: 1560 + 472 * (index % 2); y: 120 + 300 * Math.floor((index - root.first) / 2)
            width: 448; height: 296
            Rectangle {
                id: frame
                width: 448; height: 252
                color: root.ground
                border { width: 1; color: "#2a2a2a" }
                Image { anchors { fill: parent; margins: 1 } source: exit.modelData.url; sourceSize.width: 448; fillMode: Image.PreserveAspectFit; asynchronous: true }
            }
            Rectangle { anchors { fill: frame; margins: -4 } visible: exit.on; color: "transparent"; border { width: 4; color: "#c6ff00" } }
            Row {
                y: 252; height: 44
                spacing: 10
                Exit { anchors.verticalCenter: parent.verticalCenter; text: "A" + (exit.index + 1) }
                Mono { anchors.verticalCenter: parent.verticalCenter; width: 260; elide: Text.ElideRight; text: exit.modelData.name; color: "#e8e6df" }
            }
            Mono { x: 448 - width; y: 252; height: 44; verticalAlignment: Text.AlignVCenter; color: "#c6ff00"; font.pixelSize: 14; text: exit.index === Switch.hanging && root.t.id === Themes.now.theme ? "on now" : exit.on ? "chosen" : "" }
            TapHandler { onTapped: Switch.pick = exit.index; onDoubleTapped: { Switch.pick = exit.index; Switch.apply(false) } }
        }
    }
}
