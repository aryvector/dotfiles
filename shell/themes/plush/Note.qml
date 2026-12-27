import QtQuick
import Quickshell
import qs.core
import qs.services
import "../../services/share.js" as Share

// A letter on a cushion. The whale brings the critical ones on a pink one. A click does what it offers, or else opens a long
// one; the x or a pull to the right is away. `plain` is the one in the list.
Item {
    id: root
    required property var t
    required property var note
    property bool open: false
    property bool plain: false
    property bool chosen: false      // by the keys, in the list
    property bool led: false         // the whale carries it
    readonly property var c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property bool longer: open || body.truncated || title.truncated
    readonly property real inset: led ? 150 : plain ? 92 : 108       // where the words begin

    width: 700
    height: card.height + (plain ? 0 : 14)

    Item {
        id: card
        width: root.width
        height: Math.max(root.led ? 168 : root.plain ? 104 : 124, words.y + words.height + (buttons.visible ? 62 : 0) + (root.plain ? 18 : 28))

        Loader { anchors.fill: parent; active: !root.plain; sourceComponent: Cushion { c: root.c; pink: root.led || root.note.critical; pull: 7; corner: 42 } }
        Rectangle { visible: root.plain; anchors.fill: parent; radius: 26; color: root.chosen ? root.c.raised : root.note.critical ? root.c.pink1 : root.c.field; border { width: 4; color: root.chosen ? root.c.acc : root.c.line } }

        MouseArea {
            id: area
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            drag { target: card; axis: Drag.XAxis; minimumX: 0; filterChildren: true }
            property bool swiped: false
            onPressed: { back.stop(); swiped = false }
            onPositionChanged: if (drag.active) swiped = true
            onReleased: if (card.x > 170) root.note.drop(); else back.start()
            onCanceled: back.start()
            onClicked: event => {
                if (swiped) return;
                if (event.button === Qt.RightButton) return root.note.drop();
                if (root.note.answers) return root.note.click();
                if (root.longer) root.open = !root.open; else root.note.click();
            }

            // The whale, the program, or what was sent along with the program on its corner.
            Sewn { visible: root.led; t: root.t; light: Look.light; name: "whale"; x: 22; y: 22; width: 116; height: 112 }
            Toy { visible: !root.led && !picture.visible; x: root.plain ? 22 : 34; y: root.plain ? 22 : 32; width: 56; t: root.t; c: root.c; app: root.note.who }
            Rectangle { visible: picture.visible; x: picture.x - 4; y: picture.y - 4; width: picture.width + 8; height: picture.height + 8; radius: 8; color: root.c.line }
            Image {
                id: picture
                visible: status === Image.Ready && !root.led
                x: root.plain ? 24 : 36; y: root.plain ? 24 : 34
                width: 54; height: 54
                source: root.note.picture
                sourceSize.width: 120
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: false
                Toy { x: 32; y: 32; width: 32; t: root.t; c: root.c; app: root.note.who }
            }
            Column {
                id: words
                x: root.inset; y: root.plain ? 14 : 28
                width: root.width - x - (root.plain ? 22 : 40)
                spacing: 3
                Txt { t: root.t; width: parent.width - 220; text: root.note.app.toLowerCase(); color: root.led || root.note.critical ? root.c.fg : root.c.muted; font { pixelSize: 19 } }
                Big {
                    id: title
                    t: root.t
                    width: parent.width
                    text: root.note.title
                    color: root.c.fg
                    maximumLineCount: root.open ? 6 : 1
                    wrapMode: root.open ? Text.Wrap : Text.NoWrap
                    font.pixelSize: root.plain ? 25 : 30
                }
                Flickable {
                    visible: !!root.note.body
                    width: parent.width
                    height: Math.min(contentHeight, 392)
                    contentHeight: body.height
                    clip: contentHeight > height
                    interactive: clip
                    boundsBehavior: Flickable.StopAtBounds
                    // A Flickable keeps a press from what is under it. The area around the letter hears of this one, and counts the click.
                    MouseArea { anchors.fill: parent; acceptedButtons: area.acceptedButtons }
                    Txt {
                        id: body
                        t: root.t
                        width: parent.width
                        text: root.note.body
                        color: root.c.fg
                        elide: root.open ? Text.ElideNone : Text.ElideRight
                        maximumLineCount: root.open ? 1000 : 2
                        wrapMode: Text.Wrap
                        lineHeight: 28; lineHeightMode: Text.FixedHeight
                    }
                }
            }
        }
        Row {
            id: buttons
            visible: root.note.actions.length > 0
            x: words.x
            anchors { bottom: parent.bottom; bottomMargin: root.plain ? 16 : 26 }
            spacing: 12
            readonly property real most: Share.most(buttons, words.width)
            Repeater {
                model: root.note.actions
                Pill { required property var modelData; required property int index; t: root.t; c: root.c; text: modelData.text.toLowerCase(); on: index === 0; most: Math.min(180, buttons.most - 40); onClicked: root.note.run(modelData.id) }
            }
        }
        Row {
            id: side
            anchors { right: away.left; rightMargin: 12 }
            y: words.y
            spacing: 14
            Txt {
                t: root.t
                visible: root.longer
                text: root.open ? "less" : "more"
                color: root.c.fg
                font { pixelSize: 19; weight: Font.DemiBold; underline: at.containsMouse }
                MouseArea { id: at; anchors { fill: parent; margins: -8 } hoverEnabled: true; onClicked: root.open = !root.open }
            }
            Txt { t: root.t; text: root.note.when; color: root.led || root.note.critical ? root.c.fg : root.c.muted; font.pixelSize: 19 }
        }
        Rectangle {
            id: away
            anchors { right: parent.right; rightMargin: root.plain ? 14 : 30 }
            y: words.y - 6
            width: 36; height: 36; radius: 18
            color: at2.containsMouse ? root.c.acc : root.c.field
            border { width: 3.500; color: root.c.line }
            Sign { anchors.centerIn: parent; size: 20; weight: 3.6; name: "x"; color: at2.containsMouse ? root.c.onAcc : root.c.fg }
            MouseArea { id: at2; anchors { fill: parent; margins: -6 } hoverEnabled: true; onClicked: root.note.drop() }
        }
        NumberAnimation { id: back; target: card; property: "x"; to: 0; duration: 120; easing.type: Easing.OutQuad }
    }
}
