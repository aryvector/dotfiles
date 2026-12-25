import QtQuick
import Quickshell
import qs.services

// The list behind "new": the days, and in each the programs with what they sent.
Column {
    id: root
    required property var t
    required property var c
    property real most: 1000             // no higher than this
    Item {
        width: parent.width
        height: 58
        Mono { t: root.t; x: 24; anchors.verticalCenter: parent.verticalCenter; text: "// notifications · " + (Notifs.all.length || "none"); color: root.c.muted; font { pixelSize: 15; letterSpacing: 1.2 } }
        Row {
            anchors { right: parent.right; rightMargin: 24; verticalCenter: parent.verticalCenter }
            spacing: 10
            Press { t: root.t; c: root.c; calm: true; height: 32; text: Notifs.quiet ? "quiet: on" : "quiet: off"; on: Notifs.quiet; onClicked: Notifs.toggleQuiet() }
            Press { t: root.t; c: root.c; calm: true; height: 32; visible: Notifs.all.length > 0; text: "clear all"; onClicked: Notifs.clear() }
        }
    }
    Serif { visible: !Notifs.all.length; t: root.t; x: 24; height: 60; text: "no notifications"; color: root.c.muted; font.italic: true }
    Flickable {
        id: view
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
                    Item {
                        visible: group.modelData.first
                        width: parent.width; height: 44
                        Kana { x: 24; anchors.verticalCenter: parent.verticalCenter; text: group.modelData.day === "today" ? "今日" : group.modelData.day === "yesterday" ? "昨日" : "以前"; color: root.c.acc; font.pixelSize: 20 }
                        Mono { t: root.t; x: 78; anchors.verticalCenter: parent.verticalCenter; text: group.modelData.day.toLowerCase(); color: root.c.fg; font.bold: true }
                        Rectangle { x: 24; anchors.bottom: parent.bottom; width: parent.width - 48; height: 2; color: root.c.fg }
                    }
                    Row {
                        x: 24
                        height: 46
                        spacing: 12
                        Emblem { t: root.t; app: group.modelData.who; width: 28; height: 28; anchors.verticalCenter: parent.verticalCenter }
                        Mono { t: root.t; anchors.verticalCenter: parent.verticalCenter; text: group.modelData.app.toLowerCase() + (group.modelData.notes.length > 1 ? " · " + group.modelData.notes.length : ""); color: root.c.muted; font { pixelSize: 15; bold: true } }
                    }
                    Repeater {
                        model: ScriptModel { values: group.modelData.notes }
                        Note { id: one; required property var modelData; width: group.width; t: root.t; c: root.c; note: modelData; onChosenChanged: if (chosen) view.see(one) }
                    }
                    Dashes { x: 24; width: parent.width - 48; height: 1; color: root.c.line }
                }
            }
        }
    }
}
