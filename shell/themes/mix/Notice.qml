import QtQuick
import qs.services

// One new notification as a panel: its picture or its program in a koma of its own, the words beside it. A click opens it, a long one unfolds first,
// the x or a pull to the right takes it away.
Item {
    id: root
    required property var t
    required property var c
    required property var note
    property bool open: false
    readonly property bool longer: open || body.truncated || title.truncated
    property real rest: 1               // of its time
    height: Math.max(112, words.height + 34)

    Timer {
        // Ten steps a second are enough for a line that gets shorter.
        interval: 100; repeat: true
        running: !root.note.critical && !hover.hovered && !hand.pressed
        onTriggered: { root.rest -= 100 / root.note.time; if (root.rest <= 0) Notifs.leave(root.note) }
    }

    Item {
        id: panel
        width: parent.width; height: parent.height
        opacity: 1 - x / 400
        NumberAnimation { id: back; target: panel; property: "x"; to: 0; duration: 120; easing.type: Easing.OutQuad }
        HoverHandler { id: hover }

        Comb { width: 34; height: parent.height; toLeft: true; seed: root.note.critical ? 3 : 7; ink: root.note.critical ? root.c.acc : root.c.back }
        Rectangle { x: 30; width: parent.width - x; height: parent.height; color: root.c.bg; border { width: root.note.critical ? 4 : 2; color: root.note.critical ? root.c.acc : root.c.fg } }
        MouseArea {
            id: hand
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            drag { target: panel; axis: Drag.XAxis; minimumX: 0 }
            property bool pulled: false
            onPressed: { back.stop(); pulled = false }
            onPositionChanged: if (drag.active) pulled = true
            onReleased: if (panel.x > 130) root.note.drop(); else back.start()
            onCanceled: back.start()
            onClicked: event => {
                if (pulled) return;
                if (event.button === Qt.RightButton) return root.note.drop();
                if (!root.note.answers && root.longer) root.open = !root.open; else root.note.click();
            }
        }

        // ---- the koma
        Item {
            x: 34; y: 4
            width: 108; height: parent.height - 8
            clip: true
            Ground { visible: !picture.visible; anchors.fill: parent; c: root.c }
            Image {
                id: picture
                visible: status === Image.Ready
                anchors.fill: parent
                source: root.note.picture
                sourceSize.width: 216
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: false
            }
            Emblem {
                t: root.t
                app: root.note.who
                on: root.note.critical
                width: picture.visible ? 32 : 60; height: width
                x: picture.visible ? 6 : 24
                y: picture.visible ? parent.height - 38 : (parent.height - height) / 2
            }
        }
        Rectangle { x: 142; y: 2; width: 2; height: parent.height - 4; color: root.note.critical ? root.c.acc : root.c.fg }

        // ---- the words
        Column {
            id: words
            x: 162; y: 12
            width: parent.width - x - 20
            spacing: 5
            Item {
                width: parent.width; height: 28
                Mono { t: root.t; anchors.verticalCenter: parent.verticalCenter; width: fold.x - 14; text: root.note.app.toLowerCase(); color: root.note.critical ? root.c.fg : root.c.muted; font { pixelSize: 15; bold: true; letterSpacing: 0.6 } }
                Mono { id: fold; t: root.t; anchors { right: at.left; rightMargin: 14; verticalCenter: parent.verticalCenter } text: !root.longer ? "" : root.open ? "less" : "more"; color: root.c.fg; font.pixelSize: 15; MouseArea { anchors { fill: parent; margins: -6 } onClicked: root.open = !root.open } }
                Mono { id: at; t: root.t; anchors { right: parent.right; rightMargin: 40; verticalCenter: parent.verticalCenter } text: root.note.when; color: root.c.muted; font.pixelSize: 15 }
                Cross { t: root.t; c: root.c; anchors { right: parent.right; rightMargin: -6 } onClicked: root.note.drop() }
            }
            Serif { id: title; visible: text; t: root.t; width: parent.width; wrapMode: Text.Wrap; maximumLineCount: root.open ? 6 : 2; text: root.note.title; color: root.c.fg; font { pixelSize: 23; weight: Font.DemiBold } }
            Serif { id: body; visible: text; t: root.t; width: parent.width; wrapMode: Text.Wrap; maximumLineCount: root.open ? 14 : 3; lineHeight: 1.15; text: root.note.body; color: root.c.fg; font.pixelSize: 18 }
            Row {
                visible: root.note.actions.length > 0
                topPadding: 6; bottomPadding: 4
                spacing: 8
                Repeater {
                    model: root.note.actions
                    Press { required property var modelData; t: root.t; c: root.c; height: 34; text: modelData.text; onClicked: root.note.run(modelData.id) }
                }
            }
        }

        // ---- the tape
        Item {
            visible: !root.note.critical
            x: 144; y: parent.height - 12
            width: parent.width - x - 2; height: 10
            Rectangle { y: 6; width: parent.width; height: 2; color: root.c.line }
            Rectangle { y: 5; width: parent.width * Math.max(0, root.rest); height: 4; color: root.c.acc }
            Rectangle { x: Math.max(0, parent.width * root.rest - 4); width: 4; height: 10; color: root.c.fg }
        }
    }
}
