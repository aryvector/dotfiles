import QtQuick
import Quickshell
import qs.services

// The list behind the bell: the days, and in each the programs with what they sent.
Column {
    id: root
    required property var t
    required property var c
    property real most: 1000             // no higher than this
    spacing: 10
    Row {
        spacing: 10
        Press { t: root.t; c: root.c; art: Notifs.quiet ? "s-quiet" : "s-bell"; text: Notifs.quiet ? "Quiet is on" : "Quiet"; on: Notifs.quiet; onClicked: Notifs.toggleQuiet() }
        Press { t: root.t; c: root.c; visible: Notifs.all.length > 0; text: "Clear all"; onClicked: Notifs.clear() }
    }
    Field {
        c: root.c
        width: parent.width; height: view.height + 8
        Mono { visible: !Notifs.all.length; t: root.t; x: 14; height: 72; verticalAlignment: Text.AlignVCenter; text: "no messages"; color: root.c.muted }
        Flickable {
            id: view
            width: parent.width
            height: Notifs.all.length ? Math.min(contentHeight, root.most) : 72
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
                        Mono { visible: group.modelData.first; t: root.t; bold: true; x: 14; height: 46; verticalAlignment: Text.AlignVCenter; text: group.modelData.day; color: root.c.fg }
                        Rectangle {
                            width: parent.width; height: 44
                            color: root.c.bg
                            AppSign { id: sign; x: 12; anchors.verticalCenter: parent.verticalCenter; t: root.t; c: root.c; app: group.modelData.who }
                            Mono { t: root.t; x: 60; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 120; text: group.modelData.app.toLowerCase(); color: root.c.muted }
                            Mono { visible: text > 1; t: root.t; anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } text: group.modelData.notes.length; color: root.c.muted }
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
}
