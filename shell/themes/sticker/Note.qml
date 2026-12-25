import QtQuick
import Quickshell
import qs.core
import qs.services

// A notification: a card under a strip of tape, and blink with eyes wide open. A click does what it offers, or else opens
// a long one, and it stays in the list; the x or a pull to the right is away. A critical one is pink. `plain` is the one in the list: no tape, no blink.
Item {
    id: root
    required property var t
    required property var note
    property bool open: false
    property bool plain: false
    property bool chosen: false      // by the keys, in the list
    readonly property var c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property bool longer: open || body.truncated || title.truncated
    readonly property real over: plain ? 0 : 32      // blink and the tape stand above the card
    readonly property real wide: plain ? 528 : 520

    width: plain ? 540 : 580
    height: card.height + over + 8

    Item {
        id: card
        x: root.plain ? 0 : 46; y: root.over
        width: root.wide
        height: Math.max(root.plain ? 94 : 114, words.y + words.height + (buttons.visible ? 58 : 0) + 20)

        Rectangle { x: 8; y: 8; width: parent.width; height: parent.height; radius: 18; color: root.chosen ? root.t.dark.acc : root.note.critical ? root.t.dark.pink : root.plain ? root.c.shade : root.t.dark.blue }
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
                if (root.note.answers) return root.note.click();
                if (!root.note.answers && root.longer) root.open = !root.open; else root.note.click();
            }

            // The program, or what was sent along with the program on its corner. Under blink's feet.
            Sticker { visible: !picture.visible; x: 18; y: root.plain ? 20 : 50; width: 48; height: 48; t: root.t; app: root.note.who }
            Image {
                id: picture
                visible: status === Image.Ready
                x: 18; y: root.plain ? 20 : 50
                width: 54; height: 54
                source: root.note.picture
                sourceSize.width: 120
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: false
                Rectangle { anchors { fill: parent; margins: -3 } radius: 5; color: "transparent"; border { width: 3; color: root.c.edge } }
                Sticker { x: 32; y: 32; width: 30; height: 30; t: root.t; app: root.note.who }
            }
            Mono { t: root.t; x: words.x; y: 18; width: side.x - x - 12; text: "// " + root.note.app.toLowerCase(); color: root.c.muted; font { pixelSize: 14; letterSpacing: 1.1 } }
            Column {
                id: words
                x: 88; y: 42
                width: root.wide - x - 22
                spacing: 4
                Mono {
                    id: title
                    t: root.t
                    width: parent.width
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
            anchors { right: parent.right; rightMargin: 60; top: parent.top; topMargin: 18 }
            spacing: 12
            Repeater {
                model: [root.longer ? root.open ? "less" : "more" : "", root.note.when]
                Mono {
                    id: button
                    required property string modelData
                    required property int index
                    t: root.t
                    visible: text
                    text: modelData
                    height: 20
                    color: index === 1 ? root.c.muted : root.c.fg
                    font { pixelSize: 14; underline: at.containsMouse; bold: !index }
                    MouseArea {
                        id: at
                        anchors { fill: parent; margins: -6 }
                        enabled: !button.index
                        hoverEnabled: true
                        onClicked: root.open = !root.open
                    }
                }
            }
        }
        Rectangle {
            x: root.wide - 50; y: 10
            width: 36; height: 36; radius: 18
            color: away.containsMouse ? root.t.dark.pink : root.c.card
            border { width: 3; color: root.c.edge }
            Picto { anchors.centerIn: parent; width: 16; height: 16; path: "M4 4l14 14M18 4l-14 14"; color: away.containsMouse ? root.c.ink : root.c.fg }
            MouseArea { id: away; anchors { fill: parent; margins: -5 } hoverEnabled: true; onClicked: root.note.drop() }
        }
        Tape { visible: !root.plain; x: root.wide - 214; y: -18; width: 120; rotation: 4; color: root.note.critical ? root.t.dark.acc : root.t.dark.pink }
        Blink { visible: !root.plain; t: root.t; light: Look.light; x: -46; y: -32; width: 92; mood: root.note.critical ? "sad" : "alert" }
        NumberAnimation { id: back; target: card; property: "x"; to: root.plain ? 0 : 46; duration: 120; easing.type: Easing.OutQuad }
    }
}
