import QtQuick
import Quickshell
import qs.core

// One theme in gaze: the label on the left and a slice of its desktop on the right.
Item {
    id: root
    required property var modelData      // of Switch.entries
    property real sheet: 2560
    property real home
    property bool on
    property bool move
    signal picked(bool twice)
    readonly property var t: modelData.t
    readonly property bool built: t.status !== "coming"
    readonly property bool now: !modelData.saved && t.id === Themes.now.theme
    readonly property var still: Switch.still(t.id)
    readonly property int eye: Switch.eyes(t.id, Switch.pictureOf(t.id))
    readonly property int from: Math.max(0, Math.min(960, eye - 240))      // eyes near the edge: the band stays inside the picture
    readonly property bool leaving: on && Switch.leaving
    readonly property string hanging: Switch.pictureOf(t.id).replace(/\.[^.]+$/, "").replace(/[-_]+/g, " ")

    // Leaving: the chosen band goes to where the eyes are on the real desktop, as narrow as the lids will leave it.
    y: leaving ? eye - 57 : home
    x: Switch.leaving && !on ? -sheet : 0
    Behavior on x { enabled: root.move; NumberAnimation { duration: 140; easing.type: Easing.InSine } }
    width: sheet; height: leaving ? 114 : on ? 480 : 114
    clip: true
    Behavior on y { enabled: root.move; NumberAnimation { duration: root.leaving ? 140 : 90; easing.type: Easing.InOutSine } }
    Behavior on height { enabled: root.move; NumberAnimation { duration: root.leaving ? 140 : 90; easing.type: Easing.InOutSine } }

    TapHandler { onTapped: root.picked(false); onDoubleTapped: root.picked(true) }

    Rectangle {
        id: slice
        x: root.leaving ? 0 : 340
        width: root.sheet - x; height: parent.height
        clip: true
        color: root.t.dark?.bg ?? "#0e0e0e"
        opacity: root.on ? 1 : 0.62
        Behavior on x { enabled: root.move; NumberAnimation { duration: 140; easing.type: Easing.InOutSine } }
        Image {
            // Only the slice is kept in memory, not the whole picture.
            x: root.leaving ? 0 : -Math.min(340, root.t.cut ?? 340)
            y: root.height / 2 - 240
            width: root.sheet; height: 480
            source: root.still.url
            readonly property real part: root.still.wide / 2560
            sourceSize: part === 1 ? Qt.size(root.sheet, 1440) : undefined
            sourceClipRect: Qt.rect(0, root.from * part, root.sheet * part, 480 * part)
            fillMode: part ? Image.Stretch : Image.PreserveAspectCrop
            asynchronous: true
            cache: false
            Behavior on x { enabled: root.move; NumberAnimation { duration: 140; easing.type: Easing.InOutSine } }
        }
        Rectangle { visible: root.on; width: parent.width; height: 4; color: "#c6ff00" }
        Rectangle { visible: root.on; anchors.bottom: parent.bottom; width: parent.width; height: 4; color: "#c6ff00" }
        Rectangle {
            visible: root.on && !root.leaving
            anchors { right: parent.right; rightMargin: 20; bottom: parent.bottom; bottomMargin: 18 }
            width: about.width + 20; height: 30
            color: "#0e0e0e"
            Mono { id: about; anchors.centerIn: parent; font.pixelSize: 14
                text: `true size · rows ${root.from} to ${root.from + 480} of 1440 · ` + (!root.built ? "a drawing, it is not built yet" : root.still.when ? "picture from " + root.still.when : "your own picture comes once it runs") }
        }
    }

    Item {
        visible: !root.leaving
        x: 40; y: root.on ? 30 : 13
        width: 280
        Row {
            spacing: 12
            Mono { text: root.modelData.saved ? "mix" : Switch.number(root.t); font { pixelSize: 14; bold: true } }
            Mono { visible: text; color: root.built ? "#c6ff00" : "#8a8a8a"; font.pixelSize: 14
                text: root.now ? "● on now" : !root.built ? "coming" : root.on ? "looking at you" : "" }
            Text { text: root.t.kanji ?? ""; color: "#8a8a8a"; font { family: "Noto Serif CJK JP"; pixelSize: 15 } anchors.baseline: parent.children[0].baseline }
        }
        Serif {
            id: title
            y: root.on ? 23 : 21
            width: 285
            text: root.modelData.saved?.name ?? root.t.name
            fontSizeMode: Text.HorizontalFit; minimumPixelSize: 24
            elide: Text.ElideRight
            font { italic: true; pixelSize: root.on ? 50 : 36 }
        }
        Mono { visible: !root.on; y: 68; width: 290; elide: Text.ElideRight; font.pixelSize: 14
            text: root.modelData.saved ? Switch.made(root.modelData.saved) : root.t.line ?? "" }
        Column {
            visible: root.on
            y: 102
            width: 280
            Serif { width: parent.width; wrapMode: Text.Wrap; lineHeightMode: Text.FixedHeight; lineHeight: 26; text: root.t.say ?? root.t.line ?? ""; maximumLineCount: 4 }
            Item { width: 1; height: 15 }
            Dashes { width: parent.width }
            Item { width: 1; height: 17 }
            Repeater {
                model: [
                    ["changes", Switch.brings(root.t)],
                    ["wallpaper", root.hanging || "none"],
                    ["stays", "your windows, workspaces and keys"]
                ]
                Column {
                    required property var modelData
                    width: 280
                    bottomPadding: 8
                    Mono { text: parent.modelData[0]; font.pixelSize: 14; lineHeightMode: Text.FixedHeight; lineHeight: 22 }
                    Mono { width: parent.width; wrapMode: Text.Wrap; text: parent.modelData[1]; color: "#e8e6df"; font.pixelSize: 14; lineHeightMode: Text.FixedHeight; lineHeight: 22 }
                }
            }
        }
    }
}
