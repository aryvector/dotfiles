import QtQuick
import qs.services
import "../../services/share.js" as Share

// One new notification: a box that hangs on two lines, with the picture or the program as its node and the time that is left
// as cells at its foot. A click opens it, a long one unfolds first, the x or a pull to the right takes it away.
Item {
    id: root
    required property var t
    required property var c
    required property var note
    property int drop: 24               // so long are its lines
    property bool hung: true            // else nothing is above to hang on
    property bool open: false
    readonly property bool longer: open || body.truncated || title.truncated
    property real rest: 1               // of its time
    readonly property color ink: note.critical ? c.acc : c.wire
    height: drop + box.height

    Timer {
        // Ten steps a second are enough for cells that go out.
        interval: 100; repeat: true
        running: !root.note.critical && !hover.hovered && !hand.pressed
        onTriggered: { root.rest -= 100 / root.note.time; if (root.rest <= 0) Notifs.leave(root.note) }
    }

    Repeater {      // the lines, each with an insulator
        model: root.hung ? [48, root.width - 50] : []
        Item {
            required property int modelData
            x: modelData
            Rectangle { width: 2; height: root.drop; color: root.c.muted }
            Rectangle { x: -7; y: root.drop - 16; width: 16; height: 4; color: root.c.muted }
            Rectangle { x: -4; y: root.drop - 8; width: 10; height: 8; color: root.ink }
        }
    }

    Rectangle {
        id: box
        y: root.drop
        width: parent.width; height: Math.max(116, words.height + 38)
        opacity: 1 - x / 400
        color: root.c.bg
        border { width: root.note.critical ? 4 : 2; color: root.note.critical ? root.c.acc : root.c.tone }
        NumberAnimation { id: back; target: box; property: "x"; to: 0; duration: 120; easing.type: Easing.OutQuad }
        HoverHandler { id: hover }
        MouseArea {
            id: hand
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            drag { target: box; axis: Drag.XAxis; minimumX: 0 }
            property bool pulled: false
            onPressed: { back.stop(); pulled = false }
            onPositionChanged: if (drag.active) pulled = true
            onReleased: if (box.x > 130) root.note.drop(); else back.start()
            onCanceled: back.start()
            onClicked: event => {
                if (pulled) return;
                if (event.button === Qt.RightButton) return root.note.drop();
                if (!root.note.answers && root.longer) root.open = !root.open; else root.note.click();
            }
        }

        // ---- the node
        Rectangle {
            x: parent.border.width; y: x
            width: 100; height: parent.height - 2 * y
            color: root.note.critical ? root.c.acc : root.c.card
            clip: true
            Image {
                id: picture
                visible: status === Image.Ready
                anchors.fill: parent
                source: root.note.picture
                sourceSize.width: 200
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: false
            }
            Rectangle { visible: picture.visible; y: parent.height - 32; width: 32; height: 32; color: root.note.critical ? root.c.acc : root.c.bg }
            Emblem {
                t: root.t; c: root.c
                app: root.note.who
                on: root.note.critical
                width: picture.visible ? 24 : 64; height: width
                x: picture.visible ? 4 : 18
                y: picture.visible ? parent.height - 28 : (parent.height - height) / 2
            }
        }
        Rectangle { x: 102; y: 2; width: 1; height: parent.height - 4; color: root.c.muted }

        // ---- the words
        Column {
            id: words
            x: 120; y: 10
            width: parent.width - x - 18
            spacing: 5
            Item {
                width: parent.width; height: 28
                Mono { t: root.t; anchors.verticalCenter: parent.verticalCenter; width: fold.x - 14; text: "// " + root.note.app.toLowerCase(); color: root.note.critical ? root.c.acc : root.c.muted; font { pixelSize: 14; letterSpacing: 1.1 } }
                Mono { id: fold; t: root.t; anchors { right: at.left; rightMargin: 14; verticalCenter: parent.verticalCenter } text: !root.longer ? "" : root.open ? "less" : "more"; color: root.c.fg; font.pixelSize: 14; MouseArea { anchors { fill: parent; margins: -6 } onClicked: root.open = !root.open } }
                Mono { id: at; t: root.t; anchors { right: parent.right; rightMargin: 40; verticalCenter: parent.verticalCenter } text: root.note.when; color: root.c.muted; font.pixelSize: 14 }
                Cross { t: root.t; c: root.c; anchors { right: parent.right; rightMargin: -8 } onClicked: root.note.drop() }
            }
            Mono { id: title; visible: text; t: root.t; width: parent.width; wrapMode: Text.Wrap; maximumLineCount: root.open ? 6 : 2; text: root.note.title; color: root.c.fg; font { pixelSize: 20; bold: true } }
            Mono { id: body; visible: text; t: root.t; width: parent.width; wrapMode: Text.Wrap; maximumLineCount: root.open ? 14 : 3; lineHeight: 1.2; text: root.note.body; color: root.c.fg }
            Row {
                id: acts
                readonly property real most: Share.most(acts, parent.width)
                visible: root.note.actions.length > 0
                topPadding: 6; bottomPadding: 4
                spacing: 8
                Repeater {
                    model: root.note.actions
                    Press { required property var modelData; width: Math.min(implicitWidth, acts.most); t: root.t; c: root.c; height: 34; text: modelData.text; onClicked: root.note.run(modelData.id) }
                }
            }
        }

        // ---- the time, as cells
        Seg {
            visible: !root.note.critical
            c: root.c
            x: 120; y: parent.height - 14
            height: 6
            count: Math.floor((parent.width - x - 14) / 14)
            lit: Math.ceil(count * Math.max(0, root.rest))
        }
    }
}
