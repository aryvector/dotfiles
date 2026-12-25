import QtQuick
import Quickshell
import qs.core
import qs.services

// A notification: a card under a strip of tape, and blink with eyes wide open. A click does what it offers, or else opens
// a long one; to the right is away. A critical one is pink. `plain` is the one in the list: no tape, no blink.
Item {
    id: root
    required property var t
    required property var note
    property bool open: false
    property bool plain: false
    readonly property var c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property bool longer: open || body.truncated || title.truncated
    readonly property real over: plain ? 0 : 50      // blink and the tape stand above the card
    readonly property real wide: plain ? 528 : 520

    width: plain ? 540 : 580
    height: card.height + over + 8

    Item {
        id: card
        x: root.plain ? 0 : 46; y: root.over
        width: root.wide
        height: Math.max(94, words.y + words.height + (buttons.visible ? 58 : 0) + 20)

        Rectangle { x: 8; y: 8; width: parent.width; height: parent.height; radius: 18; color: root.note.critical ? root.t.dark.pink : root.plain ? root.c.shade : root.t.dark.blue }
        Rectangle { anchors.fill: parent; radius: 18; color: root.c.card; border { width: 3; color: root.note.critical ? root.t.dark.pink : root.c.edge } }

        MouseArea {
            id: area
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            drag { target: card; axis: Drag.XAxis; minimumX: root.plain ? 0 : 46; filterChildren: true }
            property bool swiped: false
            onPressed: { back.stop(); swiped = false }
            onPositionChanged: if (drag.active) swiped = true
            onReleased: if (card.x > 170) root.note.drop(); else back.start()
            onCanceled: back.start()
            onClicked: event => {
                if (swiped) return;
                if (event.button === Qt.RightButton) return root.note.drop();
                if (root.note.answers) return root.note.run("default");
                if (root.longer) root.open = !root.open; else root.note.drop();
            }

            Sticker {
                visible: root.plain
                x: 18; y: 16
                width: 44; height: 44
                t: root.t
                app: { const found = Apps.known.find(k => k[0].test(root.note.app)); return { emblem: found?.[1] ?? "", name: root.note.app } }
            }
            Column {
                id: words
                x: root.plain ? 76 : 22; y: 16
                width: root.wide - x - 22
                spacing: 4
                Mono {
                    id: title
                    t: root.t
                    // Room for blink's feet on the left, and for the time.
                    leftPadding: root.plain ? 0 : 44
                    width: parent.width - side.width - 14
                    text: root.note.title
                    color: root.c.fg
                    maximumLineCount: root.open ? 6 : 1
                    wrapMode: root.open ? Text.Wrap : Text.NoWrap
                    lineHeight: 24; lineHeightMode: Text.FixedHeight
                    font.bold: true
                }
                Flickable {
                    visible: !!root.note.body
                    width: parent.width
                    height: Math.min(contentHeight, 364)
                    contentHeight: body.height
                    clip: contentHeight > height
                    interactive: clip
                    boundsBehavior: Flickable.StopAtBounds
                    // A Flickable keeps a press from what is under it. The area around the slip hears of this one, and counts the click.
                    MouseArea { anchors.fill: parent; acceptedButtons: area.acceptedButtons }
                    Serif {
                        id: body
                        t: root.t
                        width: parent.width
                        text: root.note.body
                        color: root.c.fg
                        elide: root.open ? Text.ElideNone : Text.ElideRight
                        maximumLineCount: root.open ? 1000 : 2
                        wrapMode: Text.Wrap
                        lineHeight: 26; lineHeightMode: Text.FixedHeight
                        font.pixelSize: 18
                    }
                }
                Mono { t: root.t; visible: root.plain; width: parent.width; text: root.note.app.toLowerCase(); color: root.c.muted; font.pixelSize: 14 }
            }
        }
        Row {
            id: buttons
            visible: root.note.actions.length > 0
            x: words.x + 3
            anchors { bottom: parent.bottom; bottomMargin: 20 }
            spacing: 13
            Repeater {
                model: root.note.actions
                Pill { required property var modelData; required property int index; t: root.t; c: root.c; text: modelData.text.toLowerCase(); on: index === 0; button: true; most: 180; onClicked: root.note.run(modelData.id) }
            }
        }
        Row {
            id: side
            anchors { right: parent.right; rightMargin: 20; top: parent.top; topMargin: 18 }
            spacing: 12
            Repeater {
                model: [root.longer ? root.open ? "less" : "more" : "", (root.plain ? "" : root.note.app.toLowerCase().slice(0, 16) + " · ") + Qt.formatTime(root.note.at, "hh:mm"), "×"]
                Mono {
                    id: button
                    required property string modelData
                    required property int index
                    t: root.t
                    visible: text
                    text: modelData
                    height: 20
                    color: index === 1 ? root.c.muted : root.c.fg
                    font { pixelSize: index === 2 ? 18 : 14; underline: at.containsMouse; bold: index !== 1 }
                    MouseArea {
                        id: at
                        anchors { fill: parent; margins: -6 }
                        enabled: button.index !== 1
                        hoverEnabled: true
                        onClicked: if (button.index === 2) root.note.drop(); else root.open = !root.open
                    }
                }
            }
        }
        Tape { visible: !root.plain; x: root.wide - 160; y: -18; width: 120; rotation: 4; color: root.note.critical ? root.t.dark.acc : root.t.dark.pink }
        Blink { visible: !root.plain; t: root.t; light: Look.light; x: -46; y: -50; width: 92; mood: root.note.critical ? "sad" : "alert" }
        NumberAnimation { id: back; target: card; property: "x"; to: root.plain ? 0 : 46; duration: 120; easing.type: Easing.OutQuad }
    }
}
