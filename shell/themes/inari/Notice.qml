import QtQuick
import qs.core
import qs.services
import "../../services/share.js" as Share
import "cut.js" as Shapes

// One new notification: a red plate with the picture or the sign of who it is from, and a dark one with the name over its edge. A click opens
// it (a long one unfolds first), the tick puts it away as read, the x, a right click or a pull to the right takes it out. An urgent one is
// the other way round, red with the dark plate beside it, and stays.
Item {
    id: root
    required property var t
    required property var c
    required property var note
    property bool open: false
    readonly property bool hard: note.critical
    readonly property color ink: hard ? c.litFg : c.fg
    readonly property color soft: hard ? "#ffe3dc" : c.muted
    readonly property bool longer: open || body.truncated || title.truncated
    property real rest: 1               // of its time
    height: panel.height

    Timer {
        interval: 200; repeat: true
        running: !root.note.critical && !hover.hovered && !hand.pressed
        onTriggered: { root.rest -= interval / root.note.time; if (root.rest <= 0) Notifs.leave(root.note) }
    }

    Item {
        id: panel
        width: parent.width
        height: plate.y + plate.height + 9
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
        Glow { visible: root.hard; x: 230; y: 60; width: 550; height: plate.height - 16 }
        Slab { x: 226; y: 6; width: Math.min(title.contentWidth, title.width) + 58; height: 60; lean: 14; fill: root.hard ? root.c.onTab : root.c.bg }      // the name can be read on any picture
        // The name over the edge, and all that is written.
        Slab { x: plate.x + 8; y: plate.y + 9; width: plate.width; height: plate.height; lean: 26; fill: root.hard ? root.c.over : root.c.red }
        Slab {
            id: plate
            x: 202; y: 52
            width: 602; height: Math.max(108, words.y + words.height - y + (root.note.actions.length ? 78 : 14))
            lean: 26
            fill: root.hard ? root.c.lit : root.c.bg
        }
        // Who it is from. Its end is as steep as the plate beside it.
        Slab {
            id: from
            y: 44
            width: 233; height: 116
            lean: 26 * height / plate.height
            fill: root.hard ? root.t.dark.ground : root.c.red
            Repeater { model: 2; Slab { required property int index; x: 36 + 70 * index; width: 16 + lean; height: 116; lean: from.lean; fill: root.hard ? root.c.lit : root.c.onTab } }
            AppSign { visible: !shown.visible; t: root.t; anchors.centerIn: parent; size: 62; app: root.note.who; ink: root.c.litFg }
            Photo { id: shown; x: 9; y: 6; width: 215; height: 104; path: Shapes.slab(215, 104, from.lean * 0.9); source: root.note.picture; cache: false }
        }
        Column {
            id: words
            x: 250; y: 6
            width: plate.x + plate.width - x - 44
            Big { id: title; t: root.t; size: 48; width: parent.width - (root.open ? keys.width : 0); wrapMode: Text.Wrap; maximumLineCount: root.open ? 6 : 1; lineHeight: 54; lineHeightMode: Text.FixedHeight; text: root.note.title || root.note.app; color: root.hard ? root.c.over : root.c.hot }
            Item { width: 1; height: 22 }
            Say { id: body; t: root.t; visible: text; size: 27; width: parent.width; wrapMode: Text.Wrap; maximumLineCount: root.open ? 14 : 2; lineHeight: 36; lineHeightMode: Text.FixedHeight; text: root.note.body; color: root.ink }
            Say { t: root.t; size: 23; width: parent.width; height: 32; verticalAlignment: Text.AlignBottom; text: (root.note.title ? root.note.app.toLowerCase() + ", " : "") + root.note.when; color: root.soft }
        }
        Row {      // all of it, away as read, and out
            id: keys
            x: plate.x + plate.width - width - 22; y: plate.y + 5
            Repeater {
                model: [...root.longer ? [[root.open ? "up" : "down", () => root.open = !root.open]] : [], ["tick", () => { root.note.read = true; Notifs.leave(root.note) }], ["x", () => root.note.drop()]]
                Item {
                    id: key
                    required property var modelData
                    width: 44; height: 40
                    Slab { visible: over.containsMouse; anchors.fill: parent; lean: 10; fill: root.hard ? root.c.onTab : root.c.lit }
                    Sign { anchors.centerIn: parent; size: 22; name: key.modelData[0]; ink: over.containsMouse ? root.c.litFg : root.ink }
                    MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: key.modelData[1]() }
                }
            }
        }
        Row {
            id: acts
            readonly property real most: Share.most(acts, words.width)
            x: plate.x + plate.width - width - 34
            y: plate.y + plate.height - 66
            spacing: 4
            Repeater { model: root.note.actions; Press { required property var modelData; width: Math.min(wish, acts.most); t: root.t; c: root.c; size: 25; height: 52; text: modelData.text; onClicked: root.note.run(modelData.id) } }
        }
    }
}
