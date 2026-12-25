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
            height: 56
            Serif { t: root.t; y: 8; width: parent.width; height: 26; text: line.modelData.name; color: root.c.fg; font.pixelSize: 21 }
            Mono { t: root.t; y: 32; width: parent.width; text: line.modelData.from + " → " + line.modelData.to; color: root.c.muted; font.pixelSize: 15 }
            Dashes { y: 55; width: parent.width; color: root.c.line }
        }
    }
}
