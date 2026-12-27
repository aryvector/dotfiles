import QtQuick
import Quickshell
import qs.core

// The change of gaze: two lids close over the desktop until only its eyes are left, the new desktop looks out, they open.
Item {
    id: root
    required property var change
    readonly property int eye: Switch.eyes(Themes.now.theme, Themes.now.wallpaper[Themes.now.theme] ?? Themes.json(Themes.now.theme).picture)
    // From the switcher the bands slide away and the chosen one becomes the band between the lids.
    readonly property bool fromBands: Switch.open
    property real upper: 0
    property real lower: 1440
    property bool named: false

    function look() { closing.stop(); upper = root.eye - 57; lower = root.eye + 57; named = root.change.full; stare.restart() }
    function open() { closing.stop(); opening.restart() }
    Component.onCompleted: { if (fromBands) Switch.leaving = true; closing.start() }

    SequentialAnimation {
        id: closing
        ParallelAnimation {
            // The lids stay away from the bands: the face does this part itself.
            NumberAnimation { target: root; property: "upper"; to: root.fromBands ? 0 : root.eye - 57; duration: root.change.full ? 140 : 90; easing.type: Easing.InOutSine }
            NumberAnimation { target: root; property: "lower"; to: root.fromBands ? 1440 : root.eye + 57; duration: root.change.full ? 140 : 90; easing.type: Easing.InOutSine }
        }
        ScriptAction { script: Themes.covered = true }
    }
    SequentialAnimation {
        id: stare
        PauseAnimation { duration: root.change.full ? 120 : 0 }
        ScriptAction { script: opening.start() }
    }
    SequentialAnimation {
        id: opening
        ParallelAnimation {
            NumberAnimation { target: root; property: "upper"; to: 0; duration: root.change.full ? 300 : 150; easing.type: Easing.OutSine }
            NumberAnimation { target: root; property: "lower"; to: 1440; duration: root.change.full ? 300 : 150; easing.type: Easing.OutSine }
        }
        ScriptAction { script: root.change.end() }
    }

    Rectangle {
        width: parent.width; height: root.upper
        clip: true
        color: "#000000"
        Mono { visible: root.named; x: 120; y: 96; text: Switch.number(Themes.json(Themes.now.theme)) + (root.change.from === title.text ? "" : "  ·  from " + root.change.from); font.pixelSize: 16 }
        Rectangle { visible: root.upper > 0; anchors.bottom: parent.bottom; width: parent.width; height: 4; color: "#c6ff00" }
    }
    Rectangle {
        y: root.lower
        width: parent.width; height: 1440 - root.lower
        clip: true
        color: "#000000"
        Rectangle { visible: root.lower < 1440; width: parent.width; height: 4; color: "#c6ff00" }
        Item {
            visible: root.named
            // Under the eyes, where the lid is still closed the longest.
            y: Math.max(960, root.eye + 160) - root.lower
            width: parent.width
            Serif { id: title; x: 112; text: Themes.json(Themes.now.theme).name; font { italic: true; pixelSize: 120 } }
            Text { anchors { left: title.right; leftMargin: 28; baseline: title.baseline } text: Themes.json(Themes.now.theme).kanji ?? ""; color: "#8a8a8a"; font { family: "Noto Serif CJK JP"; pixelSize: 40 } }
            Mono { x: 120; y: 150; text: Themes.json(Themes.now.theme).line ?? ""; font.pixelSize: 16 }
            Mono { x: parent.width - 120 - width; y: 50; text: Quickshell.env("USER") + "/switch<font color='#c6ff00'>_</font>"; textFormat: Text.StyledText; color: "#e8e6df"; font { pixelSize: 22; bold: true } }
        }
    }
}
