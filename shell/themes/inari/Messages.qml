import QtQuick
import Quickshell
import qs.services

// The list behind the bell: the days, and in each the programs with what they sent.
Column {
    id: root
    required property var t
    required property var c
    property real most: 1000             // no higher than this
    spacing: 12
    Row {
        spacing: 14
        Press { t: root.t; c: root.c; sign: Notifs.quiet ? "quiet" : "bell"; text: Notifs.quiet ? "quiet is on" : "quiet"; on: Notifs.quiet; onClicked: Notifs.toggleQuiet() }
        Press { t: root.t; c: root.c; visible: Notifs.all.length > 0; sign: "bin"; text: "clear all"; onClicked: Notifs.clear() }
    }
    Say { visible: !Notifs.all.length; t: root.t; height: 64; verticalAlignment: Text.AlignVCenter; text: "no messages"; color: root.c.muted }
    Flickable {
        id: view
        visible: Notifs.all.length > 0
        width: parent.width
        height: Math.min(contentHeight, root.most)
        contentHeight: groups.height
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        function see(item) {
            const y = item.mapToItem(groups, 0, 0).y;
            contentY = Math.max(0, Math.min(y - 40, Math.max(contentY, y + item.height - height)));
        }
        Column {
            id: groups
            width: view.width
            Repeater {
                model: ScriptModel { values: Notifs.groups; objectProp: "key" }
                Column {
                    id: group
                    required property var modelData
                    width: groups.width
                    Head { visible: group.modelData.first; t: root.t; c: root.c; text: group.modelData.day.toLowerCase() }
                    Item {
                        width: parent.width; height: 52
                        AppSign { x: 8; anchors.verticalCenter: parent.verticalCenter; size: 34; t: root.t; ink: root.c.acc; app: group.modelData.who }
                        Say { t: root.t; size: 24; x: 54; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 110; text: group.modelData.app.toLowerCase(); color: root.c.muted }
                        Say { visible: group.modelData.notes.length > 1; t: root.t; size: 24; anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } text: group.modelData.notes.length; color: root.c.muted }
                    }
                    Repeater {
                        model: ScriptModel { values: group.modelData.notes }
                        Post { id: one; required property var modelData; width: group.width; t: root.t; c: root.c; note: modelData; onChosenChanged: if (chosen) view.see(one) }
                    }
                }
            }
        }
    }
}
