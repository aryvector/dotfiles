import QtQuick
import qs.core

// The wallpapers of one theme: strips cut at the eyes, and the chosen one whole.
Item {
    id: root
    readonly property var t: Switch.t
    readonly property var p: Switch.pictures[Switch.pick] ?? Switch.pictures[0]
    readonly property color ground: t.dark.slab ?? t.dark.bg      // behind a cut-out figure
    readonly property int first: Math.max(0, Math.min(Switch.pick - 4, Switch.pictures.length - 8))

    Item {
        x: 40; y: 184
        width: 280
        Row {
            spacing: 12
            Mono { text: Switch.number(root.t); font { pixelSize: 14; bold: true } }
            Text { text: root.t.kanji ?? ""; color: "#8a8a8a"; font { family: "Noto Serif CJK JP"; pixelSize: 15 } anchors.baseline: parent.children[0].baseline }
        }
        Serif { y: 23; width: 285; text: root.t.name; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 24; font { italic: true; pixelSize: 50 } }
        Column {
            y: 102
            width: 280
            Serif { width: parent.width; wrapMode: Text.Wrap; lineHeightMode: Text.FixedHeight; lineHeight: 26; text: root.t.prints ?? "Its pictures hang as they are." }
            Item { width: 1; height: 15 }
            Dashes { width: parent.width }
            Item { width: 1; height: 17 }
            Repeater {
                model: [["on the desk", root.t.hangs ?? "all of it, behind everything"], ["yours", "add any picture to the folder of this theme"]]
                Column {
                    required property var modelData
                    bottomPadding: 8
                    Mono { text: parent.modelData[0]; font.pixelSize: 14; lineHeightMode: Text.FixedHeight; lineHeight: 22 }
                    Mono { width: 280; wrapMode: Text.Wrap; text: parent.modelData[1]; color: "#e8e6df"; font.pixelSize: 14; lineHeightMode: Text.FixedHeight; lineHeight: 22 }
                }
            }
        }
    }

    Repeater {
        model: Switch.pictures
        Item {
            id: strip
            required property var modelData
            required property int index
            readonly property bool on: index === Switch.pick
            visible: index >= root.first && index < root.first + 8
            x: 340; y: 184 + 120 * (index - root.first)
            z: on ? 1 : 0
            width: 840; height: 114
            Rectangle {
                anchors.fill: parent
                clip: true
                color: root.ground
                opacity: strip.on ? 1 : 0.62
                Image {
                    width: 1280; height: implicitHeight
                    y: 57 - strip.modelData.eye * height
                    sourceSize.width: 1280
                    x: -220
                    source: strip.modelData.url
                    asynchronous: true
                }
            }
            Rectangle { anchors { fill: parent; margins: -4 } visible: strip.on; color: "transparent"; border { width: 4; color: "#c6ff00" } }
            Rectangle {
                anchors.bottom: parent.bottom
                width: tag.width + 20; height: 28
                color: "#0e0e0e"
                Row {
                    id: tag
                    anchors.centerIn: parent
                    spacing: 10
                    Mono { text: strip.modelData.name; color: "#e8e6df"; font.pixelSize: 14 }
                    Mono { visible: text; color: "#c6ff00"; font.pixelSize: 14; text: strip.index === Switch.hanging && root.t.id === Themes.now.theme ? "● on now" : strip.on ? "looking at you" : "" }
                }
            }
            TapHandler { onTapped: Switch.pick = strip.index; onDoubleTapped: { Switch.pick = strip.index; Switch.apply(false) } }
        }
    }
    Rectangle {
        x: 340; y: 184 + 120 * Math.min(8, Switch.pictures.length)
        width: 840; height: 114
        color: "transparent"
        border { width: 1; color: "#555555" }
        Cap { anchors.centerIn: parent; keys: ["+"]; says: "add a picture: opens the folder"; onClicked: Switch.add() }
    }

    Rectangle {
        x: 1220; y: 184
        width: 1280; height: 720
        color: root.ground
        border { width: 1; color: "#2a2a2a" }
        Image { id: large; anchors { fill: parent; margins: 1 } source: root.p.url; sourceSize.width: 1280; fillMode: Image.PreserveAspectFit; asynchronous: true }
        // What the desktop shows of it, when that is not all: [x, y, width, height as shares, what to say].
        Item {
            visible: !!root.t.zone && !!root.p.url
            readonly property var zone: root.t.zone ?? [0, 0, 1, 1, ""]
            x: zone[0] * 1280; y: zone[1] * 720
            width: zone[2] * 1280; height: zone[3] * 720
            Rectangle { anchors.fill: parent; color: "transparent"; border { width: 2; color: "#c6ff00" } }
            Rectangle { y: -30; width: words.width + 16; height: 26; color: "#0e0e0e"; Mono { id: words; anchors.centerIn: parent; text: parent.parent.zone[4]; color: "#e8e6df"; font.pixelSize: 14 } }
        }
    }
    Column {
        x: 1220; y: 936
        Mono { text: root.p.file ? root.p.file + " · from your pictures" : "nothing hangs here" }
        Serif { topPadding: 4; width: 440; text: root.p.name; elide: Text.ElideRight; font { italic: true; pixelSize: 64 } }
        Mono { topPadding: 14; lineHeightMode: Text.FixedHeight; lineHeight: 24; text: root.p.file ? "it changes the moment you press enter.\nthe strips on the left are cut at the eyes." : "the theme stands on its own colours." }
    }
    Column {
        visible: !!root.p.before
        x: 1700; y: 936
        Mono { text: "// before"; font.pixelSize: 14; bottomPadding: 10 }
        Dashes { width: 340 }
        Item { width: 1; height: 14 }
        Image { width: 320; height: 180; sourceSize.width: 320; fillMode: Image.PreserveAspectCrop; source: root.p.before; asynchronous: true }
        Item { width: 1; height: 12 }
        Cap { keys: ["o"]; says: "hold to see it large" }
    }
}
