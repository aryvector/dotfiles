import QtQuick
import Quickshell.Hyprland
import qs.services

// One member of the party: its window whole and upright, and under it a leaning plate with key, emblem, name and title.
Item {
    id: root
    required property var t
    required property int index
    required property var cell      // its place, from ranks.js
    property var w: null            // the window; nothing is drawn without one
    property bool on: false
    property bool capture: false
    readonly property alias view: view

    readonly property var c: t.now
    readonly property int edge: on ? 10 : 3
    readonly property color ink: on ? c.acc : c.fg
    readonly property var app: Apps.of(w)
    readonly property string title: Apps.title(w)

    visible: w
    x: cell.x
    y: cell.y
    z: on ? 1 : 0
    width: cell.w
    height: cell.h

    // The plate leans about its top left corner. It lies under the picture, so its edge covers nothing of the window.
    Slant {
        id: plate
        readonly property real keyWidth: 0.74 * height
        readonly property real rise: (root.title ? 0.1 : 0.25) * height      // of the emblem and the name
        readonly property color text: root.on ? root.c.black : root.c.fg
        x: -lean * height / 2
        y: root.height
        width: root.width
        height: root.cell.plate

        Rectangle { anchors { fill: parent; margins: -root.edge } antialiasing: true; color: root.ink }
        Rectangle { anchors.fill: parent; antialiasing: true; color: root.on ? root.c.acc : root.c.bg }
        Rectangle {
            width: plate.keyWidth
            height: parent.height
            antialiasing: true
            color: plate.text
            Display {
                t: root.t
                anchors.centerIn: parent
                text: "JKLMUIOP"[root.index]
                color: root.on ? root.c.acc : root.c.bg
                font.pixelSize: 0.62 * plate.height
            }
        }
        Slant {
            lean: -parent.lean
            x: plate.keyWidth + 12
            y: plate.rise
            width: 0.5 * plate.height
            height: width
            Emblem { anchors.fill: parent; t: root.t; w: root.w; on: !root.on }
        }
        Display {
            t: root.t
            x: plate.keyWidth + 0.5 * plate.height + 24
            y: plate.rise
            width: plate.width - x - 20
            height: 0.5 * plate.height
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
            // Smaller first, and then cut: Qt does only one of the two.
            font.pixelSize: natural.font.pixelSize * Math.max(0.6, Math.min(1, 0.97 * width / Math.max(1, natural.advanceWidth)))
            text: root.app.name
            color: plate.text
        }
        TextMetrics { id: natural; font { family: root.t.fonts.display; capitalization: Font.AllUppercase; pixelSize: 0.56 * plate.height } text: root.app.name }
        Slant {
            lean: -parent.lean
            x: plate.keyWidth + 14
            y: 0.92 * plate.height - height
            width: plate.width - plate.keyWidth - 30
            height: 20
            Text {
                anchors.fill: parent
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideRight
                textFormat: Text.PlainText
                text: root.title
                color: plate.text
                font { family: root.t.fonts.mono; pixelSize: 15 }
            }
        }
    }
    Rectangle { anchors { fill: parent; margins: -root.edge; bottomMargin: -3 } color: root.ink }
    Rectangle { anchors.fill: parent; color: root.c.card }
    Emblem {
        visible: !view.hasContent
        t: root.t
        w: root.w
        anchors.centerIn: parent
        width: 0.6 * Math.min(root.width, root.height)
        height: width
    }
    Rectangle { visible: view.hasContent; anchors { fill: view; margins: -2 } color: root.c.fg }
    WindowView {
        id: view
        w: root.w
        capture: root.capture
        every: root.on ? 33 : 400
        anchors.centerIn: parent
        width: root.cell.pw
        height: root.cell.ph
        // Text shrunk by more than half loses strokes otherwise.
        layer { enabled: view.hasContent; mipmap: true; smooth: true; textureSize: Qt.size(2 * width, 2 * height) }
        // The window got another size since Hyprland was asked. The layout takes sizes only from there, so ask again.
        onSourceSizeChanged: if (sourceSize.height > 0 && Math.abs(sourceSize.width / sourceSize.height * height / width - 1) > 0.01) Hyprland.refreshToplevels()
    }
}
