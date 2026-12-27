import QtQuick
import Quickshell.Hyprland
import qs.services
import "../../services/share.js" as Share

// One new notification in her text box. The hearts on the tag are the time that is left; under the mouse they stay. A click
// opens it, a long one unfolds first, the x or a pull to the right takes it away. The round buttons: all of them in the list,
// open this one, put all of them away.
Item {
    id: root
    required property var t
    required property var c
    required property var note
    property bool open: false
    readonly property bool longer: open || body.truncated || title.truncated
    property real rest: 1               // of its time
    height: Math.max(150, words.height + 62)

    Timer {
        interval: 200; repeat: true
        running: !root.note.critical && !hover.hovered && !hand.pressed
        onTriggered: { root.rest -= interval / root.note.time; if (root.rest <= 0) Notifs.leave(root.note) }
    }

    Item {
        id: panel
        width: parent.width; height: parent.height
        opacity: 1 - x / 600
        NumberAnimation { id: back; target: panel; property: "x"; to: 0; duration: 120; easing.type: Easing.OutQuad }
        HoverHandler { id: hover }

        Paper { anchors.fill: parent }
        MouseArea {
            id: hand
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            drag { target: panel; axis: Drag.XAxis; minimumX: 0 }
            property bool pulled: false
            onPressed: { back.stop(); pulled = false }
            onPositionChanged: if (drag.active) pulled = true
            onReleased: if (panel.x > 160) root.note.drop(); else back.start()
            onCanceled: back.start()
            onClicked: event => {
                if (pulled) return;
                if (event.button === Qt.RightButton) return root.note.drop();
                if (!root.note.answers && root.longer) root.open = !root.open; else root.note.click();
            }
        }
        Tag { x: 36; y: -36; c: root.c; text: root.note.app; hearts: root.note.critical ? 1 : Math.ceil(root.rest * 12) / 12; most: 520 }

        Item {
            id: face
            x: 44; y: 36
            width: 76; height: 76
            Image { id: picture; visible: status === Image.Ready; anchors.fill: parent; source: root.note.picture; sourceSize.width: 152; fillMode: Image.PreserveAspectCrop; asynchronous: true; cache: false; Rectangle { anchors.fill: parent; color: "transparent"; border { width: 2; color: root.c.paperLine } } }
            Emblem { visible: !picture.visible; anchors.centerIn: parent; width: 64; height: 64; t: root.t; app: root.note.who; on: root.note.critical }
        }
        Row {
            anchors { right: parent.right; rightMargin: 14 }
            y: 8
            spacing: 12
            Mono { t: root.t; anchors.verticalCenter: parent.verticalCenter; visible: root.longer; text: root.open ? "less" : "more"; color: root.c.paperFg; MouseArea { anchors { fill: parent; margins: -6 } onClicked: root.open = !root.open } }
            Mono { id: at; t: root.t; anchors.verticalCenter: parent.verticalCenter; text: root.note.when; color: root.c.paperSoft }
            Cross { t: root.t; c: root.c; ink: root.c.paperFg; onClicked: root.note.drop() }
        }
        Column {
            id: words
            x: 136; y: 34
            width: parent.width - x - 30
            spacing: 6
            Hand { id: title; visible: text; width: parent.width; wrapMode: Text.Wrap; maximumLineCount: root.open ? 6 : 2; text: root.note.title; color: root.c.paperFg }
            Mono { id: body; t: root.t; visible: text; width: parent.width; wrapMode: Text.Wrap; maximumLineCount: root.open ? 14 : 3; text: root.note.body; color: root.c.paperSoft }
            Row {
                id: acts
                readonly property real most: Share.most(acts, parent.width - 200)
                visible: root.note.actions.length > 0
                topPadding: 6
                spacing: 8
                Repeater { model: root.note.actions; Press { required property var modelData; width: Math.min(implicitWidth, acts.most); t: root.t; c: root.c; paper: true; height: 38; text: modelData.text; onClicked: root.note.run(modelData.id) } }
            }
        }
        Row {
            anchors { right: parent.right; rightMargin: 26 }
            y: parent.height - 28
            spacing: 14
            Round { c: root.c; what: "menu"; onClicked: Hyprland.dispatch('hl.dsp.event("aryshell notices")') }
            Round { c: root.c; what: "next"; onClicked: root.note.click() }
            Round { c: root.c; what: "skip"; onClicked: Notifs.shown.slice().forEach(one => Notifs.leave(one)) }
        }
    }
}
