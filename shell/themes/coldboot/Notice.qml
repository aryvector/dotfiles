import QtQuick
import qs.services
import "../../services/share.js" as Share

// "Message from …": one new notification as a window with the sign of a message, a few lines, its own buttons and OK. OK reads
// it, a click on the words opens it (a long one unfolds first), the x or a pull to the right takes it away. A critical one is red.
Item {
    id: root
    required property var t
    required property var c
    required property var note
    property bool open: false
    readonly property bool longer: open || body.truncated || title.truncated
    property real rest: 1               // of its time
    height: panel.height

    Timer {
        interval: 200; repeat: true
        running: !root.note.critical && !hover.hovered && !hand.pressed
        onTriggered: { root.rest -= interval / root.note.time; if (root.rest <= 0) Notifs.leave(root.note) }
    }

    Win {
        id: panel
        readonly property bool red: root.note.critical
        t: root.t
        c: red ? Object.assign({}, root.c, { edge: root.c.hot, edgeOff: root.c.hot, muted: root.c.hot }) : root.c
        width: parent.width
        height: 60 + Math.max(84, words.height + 18) + 60
        title: "Message from " + root.note.app
        buttons: [["min", () => Notifs.leave(root.note)], ["close", () => root.note.drop()]]
        onMenu: root.open = !root.open
        opacity: 1 - x / 600
        NumberAnimation { id: back; target: panel; property: "x"; to: 0; duration: 120; easing.type: Easing.OutQuad }
        HoverHandler { id: hover }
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
        Item {
            x: 20; y: 18
            width: 80; height: 80
            Art { visible: !shown.visible; name: panel.red ? "alarm" : "message" }
            Rectangle { visible: shown.visible; anchors.fill: parent; color: root.c.card; border { width: 2; color: panel.c.edge } }
            Image { id: shown; visible: status === Image.Ready; anchors { fill: parent; margins: 4 } source: root.note.picture; sourceSize.width: 144; fillMode: Image.PreserveAspectCrop; asynchronous: true; cache: false }
        }
        Column {
            id: words
            x: 120; y: 14
            width: parent.width - x - 20
            Mono { id: title; t: root.t; visible: text; bold: true; width: parent.width; wrapMode: Text.Wrap; maximumLineCount: root.open ? 6 : 1; lineHeight: 38; lineHeightMode: Text.FixedHeight; text: root.note.title; color: root.c.fg }
            Mono { id: body; t: root.t; visible: text; width: parent.width; wrapMode: Text.Wrap; maximumLineCount: root.open ? 14 : 2; lineHeight: 38; lineHeightMode: Text.FixedHeight; text: root.note.body; color: root.c.fg }
        }
        Mono { t: root.t; x: 20; y: parent.height - 46; width: acts.x - 30; text: root.note.when; color: root.c.muted }
        Row {
            id: acts
            anchors { right: parent.right; rightMargin: 14 }
            y: parent.height - 60
            spacing: 10
            Row {
                id: own
                readonly property real most: Share.most(own, panel.inner.width - 260)
                spacing: 10
                Repeater { model: root.note.actions; Press { required property var modelData; width: Math.min(implicitWidth, own.most); t: root.t; c: panel.c; text: modelData.text; onClicked: root.note.run(modelData.id) } }
            }
            Press { visible: root.longer; t: root.t; c: panel.c; text: root.open ? "Less" : "More"; onClicked: root.open = !root.open }
            Press { t: root.t; c: panel.c; width: 110; text: "OK"; bold: true; dots: true; onClicked: { root.note.read = true; Notifs.leave(root.note) } }
        }
    }
}
