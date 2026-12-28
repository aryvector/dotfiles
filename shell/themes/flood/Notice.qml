import QtQuick
import qs.core
import qs.services
import "../../services/share.js" as Share

// One new notification: a sheet with the ringed eye, who it is from and a few lines. A click opens it (a long one unfolds first),
// the tick puts it away as read, the x, a right click or a pull to the right takes it out. An urgent one burns and stays.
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
        t: root.t; c: root.c
        active: root.note.critical
        lively: Look.motion === "full" && !Busy.on
        seed: root.note.title.length + 3
        head: root.note.critical ? 34 : 8        // room for the flames
        eyes: false
        width: parent.width
        height: head + 8 + Math.max(164, words.height + 38) + (root.note.actions.length ? 70 : 0)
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
        Eye { visible: !shown.visible; c: root.c; r: 52; count: 4; seed: root.note.title.length + 2; x: 28; y: 30; socket: root.c.steps !== "" }
        Item {
            visible: shown.visible
            x: 28; y: 30; width: 104; height: 104
            Sheet { anchors.fill: parent; fill: root.c.ghost; ink: panel.active ? root.c.rim : root.c.rimOff; thick: 4; seed: 7 }
            Image { id: shown; visible: status === Image.Ready; anchors { fill: parent; margins: 4 } source: root.note.picture; sourceSize.width: 192; fillMode: Image.PreserveAspectCrop; asynchronous: true; cache: false }
        }
        Column {
            id: words
            x: 158; y: 18
            width: parent.width - x - 26
            Item {
                width: parent.width; height: 34
                Say { t: root.t; size: 24; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, parent.width - 130 - when.width - 24); id: from; text: root.note.app.toLowerCase(); color: root.note.critical ? root.c.hot : root.c.muted }
                Say { id: when; t: root.t; size: 24; anchors.verticalCenter: parent.verticalCenter; x: from.width + 18; text: root.note.when; color: root.c.muted }
            }
            Big { id: title; t: root.t; visible: text; size: 32; width: parent.width; wrapMode: Text.Wrap; maximumLineCount: root.open ? 6 : 1; lineHeight: 46; lineHeightMode: Text.FixedHeight; text: root.note.title; color: root.c.fg }
            Say { id: body; t: root.t; visible: text; size: 27; width: parent.width; wrapMode: Text.Wrap; maximumLineCount: root.open ? 14 : 2; lineHeight: 37; lineHeightMode: Text.FixedHeight; text: root.note.body; color: root.c.fg }
        }
        Row {      // all of it, away as read, and out
            anchors { right: parent.right; rightMargin: 14 }
            y: 12
            Repeater {
                model: [...root.longer ? [[root.open ? "up" : "down", () => root.open = !root.open]] : [], ["tick", () => { root.note.read = true; Notifs.leave(root.note) }], ["x", () => root.note.drop()]]
                Item {
                    id: key
                    required property var modelData
                    width: 42; height: 42
                    Sheet { visible: over.containsMouse; anchors.fill: parent; fill: root.c.lit; seed: 3 }
                    Sign { anchors.centerIn: parent; size: 26; thick: 3; name: key.modelData[0]; ink: over.containsMouse ? root.c.litFg : root.c.fg }
                    MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: key.modelData[1]() }
                }
            }
        }
        Row {
            id: acts
            readonly property real most: Share.most(acts, panel.inner.width - 52)
            anchors { right: parent.right; rightMargin: 26 }
            y: parent.height - 72
            spacing: 12
            Repeater { model: root.note.actions; Press { required property var modelData; width: Math.min(wish, acts.most); t: root.t; c: root.c; size: 25; height: 54; text: modelData.text; onClicked: root.note.run(modelData.id) } }
        }
    }
}
