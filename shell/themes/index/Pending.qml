import QtQuick
import qs.services

// Every update that waits.
Column {
    id: root
    required property var s
    Section { width: parent.width; height: 46; s: root.s; title: "waiting"; count: Updates.list.length }
    Pill { s: root.s; on: true; text: "install"; onClicked: Updates.install() }
    ListView {
        width: parent.width
        height: Math.min(contentHeight, 966)
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: Updates.list
        delegate: Item {
            id: line
            required property var modelData
            width: ListView.view.width
            height: 56
            Serif { y: 5; width: parent.width; s: root.s; text: line.modelData.name }
            Mono { y: 32; width: parent.width; s: root.s; color: root.s.muted; font.pixelSize: 15; text: line.modelData.from + " → " + line.modelData.to }
            Dash { anchors.bottom: parent.bottom; width: parent.width; ink: root.s.line }
        }
    }
}
