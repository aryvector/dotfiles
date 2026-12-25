import QtQuick
import qs.services

// Every update that waits.
Column {
    id: root
    required property var t
    required property var c
    Head { t: root.t; c: root.c; text: "waiting"; note: Updates.list.length }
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
            height: 52
            Mono { t: root.t; y: 6; width: parent.width; text: line.modelData.name; color: root.c.fg; font { pixelSize: 15; bold: true } }
            Mono { t: root.t; y: 26; width: parent.width; text: line.modelData.from + " → " + line.modelData.to; color: root.c.muted; font.pixelSize: 14 }
            Dashes { y: 50; width: parent.width; color: root.c.faint; opacity: 0.6 }
        }
    }
}
