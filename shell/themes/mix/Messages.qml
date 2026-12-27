import QtQuick
import Quickshell
import qs.services

// The list behind the bell: the days, and in each the programs with what they sent.
Column {
    id: root
    required property var t
    required property var c
    property real most: 1000             // no higher than this
    Item {
        width: parent.width
        height: 66
        Hand { x: 22; anchors.verticalCenter: parent.verticalCenter; text: Notifs.all.length ? Notifs.all.length + (Notifs.all.length === 1 ? " line" : " lines") : "no lines"; color: root.c.fg }
        Row {
            anchors { right: parent.right; rightMargin: 22; verticalCenter: parent.verticalCenter }
            spacing: 10
            Press { t: root.t; c: root.c; text: Notifs.quiet ? "quiet: on" : "quiet: off"; on: Notifs.quiet; onClicked: Notifs.toggleQuiet() }
            Press { t: root.t; c: root.c; visible: Notifs.all.length > 0; text: "clear all"; onClicked: Notifs.clear() }
        }
        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 2; color: root.c.line }
    }
    Mono { visible: !Notifs.all.length; t: root.t; x: 24; height: 70; verticalAlignment: Text.AlignVCenter; text: "nobody has written yet"; color: root.c.muted }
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
                    Hand { visible: group.modelData.first; x: 24; height: 46; verticalAlignment: Text.AlignBottom; size: 14; text: group.modelData.day; color: root.c.muted }
                    Row {
                        x: 24
                        height: 52
                        spacing: 12
                        Emblem { t: root.t; app: group.modelData.who; anchors.verticalCenter: parent.verticalCenter }
                        Mono { t: root.t; anchors.verticalCenter: parent.verticalCenter; text: group.modelData.app.toLowerCase(); color: root.c.muted }
                        Mono { t: root.t; anchors.verticalCenter: parent.verticalCenter; visible: group.modelData.notes.length > 1; text: group.modelData.notes.length; color: root.c.muted }
                    }
                    Repeater {
                        model: ScriptModel { values: group.modelData.notes }
                        Letter { id: one; required property var modelData; width: group.width; t: root.t; c: root.c; note: modelData; onChosenChanged: if (chosen) view.see(one) }
                    }
                    Dashes { x: 24; width: parent.width - 48; height: 2; color: root.c.line }
                }
            }
        }
    }
}
