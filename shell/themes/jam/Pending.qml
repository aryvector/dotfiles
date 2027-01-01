import QtQuick
import qs.services

// Every update that waits.
Column {
    id: root
    required property var t
    required property var c
    Head { t: root.t; c: root.c; text: "waiting"; note: Updates.list.length }
    Push { t: root.t; c: root.c; size: 20; on: true; text: "install"; onClicked: Updates.install() }
    ListView {
        width: parent.width
        height: Math.min(contentHeight, 840)
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: Updates.list
        delegate: Item {
            id: line
            required property var modelData
            width: ListView.view.width
            height: 58
            Word { t: root.t; y: 6; width: parent.width; text: line.modelData.name; color: root.c.fg; font.pixelSize: 19 }
            Word { t: root.t; y: 30; width: parent.width; text: line.modelData.from + " → " + line.modelData.to; color: root.c.muted; font.pixelSize: 17 }
            Rectangle { y: 56; width: parent.width; height: 2; radius: 1; color: root.c.faint; opacity: .5 }
        }
    }
}
