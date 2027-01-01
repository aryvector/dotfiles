import QtQuick
import qs.services

// Every update that waits.
Column {
    id: root
    required property var t
    required property var c
    spacing: 8
    Head { t: root.t; c: root.c; text: "waiting"; more: Updates.list.length }
    Press { t: root.t; c: root.c; on: true; text: "install"; onClicked: Updates.install() }
    ListView {
        width: parent.width
        height: Math.min(contentHeight, 840)
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: Updates.list
        delegate: Item {
            id: line
            required property var modelData
            required property int index
            width: ListView.view.width
            height: 62
            Rectangle { anchors { fill: parent; bottomMargin: 4 } color: line.index % 2 ? "transparent" : root.c.card }
            Mono { t: root.t; x: 12; y: 4; width: parent.width - 24; elide: Text.ElideRight; text: line.modelData.name; color: root.c.fg; }
            Mono { t: root.t; x: 12; y: 30; width: parent.width - 24; elide: Text.ElideRight; text: line.modelData.from + " > " + line.modelData.to; color: root.c.muted }
        }
    }
}
