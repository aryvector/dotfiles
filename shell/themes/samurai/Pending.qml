import QtQuick
import qs.services

// Every update that waits.
Column {
    id: root
    required property var s
    spacing: 10
    Head { width: parent.width; seam: false; s: root.s; text: "waiting"; note: Updates.list.length }
    ListView {
        width: parent.width
        height: Math.min(contentHeight, 900)
        clip: true
        spacing: 6
        boundsBehavior: Flickable.StopAtBounds
        model: Updates.list
        delegate: Lean {
            id: line
            required property var modelData
            width: ListView.view.width; height: 52
            by: 13
            fill: root.s.row
            Mono { x: 30; base: 22; width: parent.width - 50; s: root.s; font.bold: true; text: line.modelData.name }
            Mono { x: 27; base: 42; width: parent.width - 50; s: root.s; color: root.s.muted; font.pixelSize: 14; text: line.modelData.from + " > " + line.modelData.to }
        }
    }
    Btn { s: root.s; height: 46; on: true; text: "install in a terminal"; onClicked: Updates.install() }
}
