import QtQuick
import QtQuick.Effects
import Quickshell
import qs.core
import qs.services

// A letter: a label with the name of the program on its strip and the sticker of the program over its corner. A click does what
// it offers, or else opens a long one; the x or a pull to the right is away. `plain` is the one in the list.
Item {
    id: root
    required property var t
    required property var note
    property bool open: false
    property bool plain: false
    property bool chosen: false      // by the keys, in the list
    readonly property var c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property bool longer: open || body.truncated || title.truncated
    readonly property real inset: plain ? 84 : 96       // where the words begin
    readonly property color ink: plain ? chosen ? c.onPick : c.fg : c.ink
    readonly property color faint: plain ? chosen ? c.onPick : c.muted : head.ink

    width: 554
    height: card.height

    Item {
        id: card
        x: root.plain ? 0 : 16
        width: root.plain ? root.width : 538
        height: Math.max(root.plain ? 104 : 126, words.y + words.height + (buttons.visible ? 56 : 0) + (root.plain ? 14 : 18))

        RectangularShadow { visible: !root.plain; anchors.fill: parent; offset.y: 6; blur: 16; color: "#7714183a" }
        Rectangle { anchors.fill: parent; color: root.plain ? root.chosen ? root.c.pick : over.hovered ? root.c.ghost : "transparent" : root.c.paper }
        Rectangle { id: head; visible: !root.plain; width: parent.width; height: 46; color: root.note.critical ? root.c.ink : root.c.dash; readonly property color ink: root.note.critical ? root.c.yellow : Look.light ? root.c.ink : "#fff7e8" }
        Rectangle { visible: root.plain && root.note.critical; width: 6; height: parent.height; color: root.c.orange }
        HoverHandler { id: over }

        MouseArea {
            id: area
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            drag { target: card; axis: Drag.XAxis; minimumX: root.plain ? 0 : 16; filterChildren: true }
            property bool swiped: false
            onPressed: { back.stop(); swiped = false }
            onPositionChanged: if (drag.active) swiped = true
            onReleased: if (card.x > 186) root.note.drop(); else back.start()
            onCanceled: back.start()
            onClicked: event => {
                if (swiped) return;
                if (event.button === Qt.RightButton) return root.note.drop();
                if (root.note.answers) return root.note.click();
                if (root.longer) root.open = !root.open; else root.note.click();
            }

            // The program, or what was sent along with the program on its corner.
            Rectangle { visible: picture.visible; x: picture.x - 5; y: picture.y - 5; width: picture.width + 10; height: picture.height + 10; color: "#fbf6ea"; rotation: picture.rotation; border { width: 1; color: "#c9bda3" } }
            Image {
                id: picture
                visible: status === Image.Ready
                x: root.plain ? 14 : 8; y: root.plain ? 22 : 30
                width: root.plain ? 54 : 68; height: width
                rotation: -5
                source: root.note.picture
                sourceSize.width: 140
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: false
            }
            Emblem { t: root.t; app: root.note.who; x: picture.visible ? picture.x + picture.width - 26 : root.plain ? 8 : -12; y: picture.visible ? picture.y + picture.height - 26 : 14; width: picture.visible ? 44 : root.plain ? 70 : 104; rotation: root.plain ? -4 : -8 }
            Txt { t: root.t; x: root.inset; y: root.plain ? 12 : 0; height: root.plain ? 24 : 46; verticalAlignment: Text.AlignVCenter; width: side.x - x - 14; text: root.note.app.toLowerCase(); color: root.faint; font { pixelSize: root.plain ? 18 : 21; weight: root.plain ? Font.DemiBold : Font.ExtraBold } }
            Column {
                id: words
                x: root.inset; y: root.plain ? 36 : 58
                width: card.width - x - 18
                spacing: 2
                Big {
                    id: title
                    t: root.t
                    width: parent.width
                    text: root.note.title
                    color: root.ink
                    maximumLineCount: root.open ? 6 : 1
                    wrapMode: root.open ? Text.Wrap : Text.NoWrap
                    font.pixelSize: root.plain ? 21 : 25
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
                        color: root.ink
                        elide: root.open ? Text.ElideNone : Text.ElideRight
                        maximumLineCount: root.open ? 1000 : root.plain ? 1 : 2
                        wrapMode: root.plain && !root.open ? Text.NoWrap : Text.Wrap
                        lineHeight: 27; lineHeightMode: Text.FixedHeight
                        font.pixelSize: 20
                    }
                }
            }
        }
        Row {
            id: buttons
            visible: root.note.actions.length > 0
            x: words.x
            anchors { bottom: parent.bottom; bottomMargin: root.plain ? 14 : 18 }
            spacing: 12
            Repeater {
                model: root.note.actions
                Rectangle {
                    id: act
                    required property var modelData
                    required property int index
                    width: Math.min(180, (words.width - 12 * (root.note.actions.length - 1)) / root.note.actions.length, word.implicitWidth + 48); height: 42
                    color: index === 0 ? root.ink : "transparent"
                    border { width: 3; color: root.ink }
                    Txt { id: word; t: root.t; anchors.centerIn: parent; width: Math.min(implicitWidth, act.width - 24); text: act.modelData.text.toLowerCase(); color: act.index ? root.ink : root.plain ? root.chosen ? root.c.pick : root.c.card : root.c.paper; font { pixelSize: 21; weight: Font.ExtraBold } }
                    MouseArea { anchors.fill: parent; onClicked: root.note.run(act.modelData.id) }
                }
            }
        }
        Row {
            id: side
            anchors { right: away.left; rightMargin: 8 }
            y: root.plain ? 12 : 0; height: root.plain ? 24 : 46
            spacing: 14
            Txt {
                t: root.t
                height: parent.height; verticalAlignment: Text.AlignVCenter
                visible: root.longer
                text: root.open ? "less" : "more"
                color: root.faint
                font { pixelSize: root.plain ? 18 : 20; weight: Font.ExtraBold; underline: at.containsMouse }
                MouseArea { id: at; anchors { fill: parent; margins: -8 } hoverEnabled: true; onClicked: root.open = !root.open }
            }
            Txt { t: root.t; height: parent.height; verticalAlignment: Text.AlignVCenter; text: root.note.when; color: root.faint; font { pixelSize: root.plain ? 18 : 20; weight: root.plain ? Font.DemiBold : Font.ExtraBold } }
        }
        Item {
            id: away
            anchors { right: parent.right; rightMargin: 8 }
            y: root.plain ? 9 : 7
            width: 32; height: root.plain ? 30 : 32
            Rectangle { anchors.fill: parent; visible: at2.containsMouse; color: root.faint; opacity: 0.25 }
            Sign { anchors.centerIn: parent; size: root.plain ? 17 : 19; weight: 4; name: "x"; color: root.faint }
            MouseArea { id: at2; anchors { fill: parent; margins: -5 } hoverEnabled: true; onClicked: root.note.drop() }
        }
        NumberAnimation { id: back; target: card; property: "x"; to: root.plain ? 0 : 16; duration: 120; easing.type: Easing.OutQuad }
    }
}
