import QtQuick
import qs.services

// Every update that waits.
Column {
    id: root
    required property var s
    Heading { width: parent.width; s: root.s; title: "waiting"; count: Updates.list.length }
    Key { s: root.s; button: true; on: true; text: "install"; onClicked: Updates.install() }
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
            Dela { y: 9; head: true; font { family: root.s.hand; pixelSize: 20 } width: parent.width; elide: Text.ElideRight; s: root.s; text: line.modelData.name }
            Mono { y: 34; width: parent.width; s: root.s; color: root.s.muted; font.pixelSize: 16; text: line.modelData.from + " → " + line.modelData.to }
            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 2; color: root.s.line }
        }
    }
}
