import QtQuick
import qs.services

// Every update that waits.
Column {
    id: root
    required property var t
    spacing: 8
    Heading { t: root.t; text: "waiting"; note: Updates.list.length }
    Key { t: root.t; ink: root.t.dark.fg; back: root.t.dark.card; size: 22; button: true; text: "install"; onClicked: Updates.install() }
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
            height: 48
            Rectangle { anchors { fill: parent; bottomMargin: 4 } color: line.index % 2 ? "transparent" : root.t.dark.card }
            Mono { t: root.t; x: 12; y: 4; width: parent.width - 24; elide: Text.ElideRight; text: line.modelData.name; color: root.t.dark.fg; font.pixelSize: 16 }
            Mono { t: root.t; x: 12; y: 24; width: parent.width - 24; elide: Text.ElideRight; text: line.modelData.from + " → " + line.modelData.to; color: root.t.dark.muted; font.pixelSize: 16 }
        }
    }
}
