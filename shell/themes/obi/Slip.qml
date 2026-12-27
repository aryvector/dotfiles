import QtQuick
import Quickshell
import qs.core
import qs.services
import "../../services/share.js" as Share

// A notification: a paper slip between the pages, in the opposite colour of the page. A click does what it offers, or
// else opens a long one, and the slip stays in the list; the x or a pull to the right is away. A critical one has a
// chartreuse stub.
Item {
    id: root
    required property var t
    required property var note
    property bool open: false
    readonly property var c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property bool longer: open || body.truncated || title.truncated

    width: 600
    height: card.height

    Item {
        id: card
        width: 600
        height: Math.max(112, words.y + words.height + (buttons.visible ? 48 : 0) + 24)

        Rectangle { anchors.fill: parent; color: root.c.slip }
        Rectangle { visible: root.note.critical; width: 10; height: parent.height; color: root.t.dark.acc }
        Dashes { upright: true; x: 10; width: 1; height: parent.height; color: root.c.onSlip }

        MouseArea {
            id: area
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            drag { target: card; axis: Drag.XAxis; minimumX: 0; filterChildren: true }
            property bool swiped: false
            onPressed: { back.stop(); swiped = false }
            onPositionChanged: if (drag.active) swiped = true
            onReleased: if (card.x > 130) root.note.drop(); else back.start()
            onCanceled: back.start()
            onClicked: event => {
                if (swiped) return;
                if (event.button === Qt.RightButton) return root.note.drop();
                if (root.note.answers) return root.note.click();
                if (!root.note.answers && root.longer) root.open = !root.open; else root.note.click();
            }

            Seal {
                x: 28; y: 24
                width: 52; height: 52
                t: root.t
                ink: root.c.onSlip
                ground: root.c.slip
                app: root.note.who
                visible: !picture.visible
            }
            // What was sent along, with the seal of the program on its corner.
            Image {
                id: picture
                visible: status === Image.Ready
                x: 28; y: 24
                width: 60; height: 60
                source: root.note.picture
                sourceSize.width: 120
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: false
                Rectangle { x: 38; y: 38; width: 30; height: 30; color: root.c.slip; Seal { anchors { fill: parent; margins: 2 } t: root.t; ink: root.c.onSlip; ground: root.c.slip; app: root.note.who } }
            }
            Mono { t: root.t; x: 102; y: 22; width: head.x - x - 12; height: 22; text: "// " + root.note.app.toLowerCase(); color: root.c.onSlip; font { pixelSize: 16; letterSpacing: 1.3 } }
            Column {
                id: words
                x: 102; y: 48
                width: 600 - x - 30
                spacing: 6
                Serif {
                    id: title
                    t: root.t
                    width: parent.width
                    topPadding: 0; bottomPadding: 0
                    text: root.note.title
                    color: root.c.onSlip
                    maximumLineCount: root.open ? 6 : 1
                    wrapMode: root.open ? Text.Wrap : Text.NoWrap
                    lineHeight: 36; lineHeightMode: Text.FixedHeight
                    font.pixelSize: 30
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
                    Mono {
                        id: body
                        t: root.t
                        width: parent.width
                        text: root.note.body
                        color: root.c.onSlip
                        elide: root.open ? Text.ElideNone : Text.ElideRight
                        maximumLineCount: root.open ? 1000 : 2
                        wrapMode: Text.Wrap
                        lineHeight: 26; lineHeightMode: Text.FixedHeight
                    }
                }
            }
        }

        Row {
            id: buttons
            readonly property real most: Share.most(buttons, 600 - x - 24)
            visible: root.note.actions.length > 0
            x: 102
            anchors { bottom: parent.bottom; bottomMargin: 20 }
            spacing: 10
            Repeater {
                model: root.note.actions
                Key { required property var modelData; t: root.t; ink: root.c.onSlip; faint: root.c.onSlip; back: root.c.slip; key: modelData.text; button: true; most: buttons.most; onClicked: root.note.run(modelData.id) }
            }
        }
        Row {
            id: head
            anchors { right: parent.right; rightMargin: 62; top: parent.top; topMargin: 22 }
            spacing: 16
            Repeater {
                model: [root.longer ? root.open ? "less" : "more" : "", root.note.when]
                Mono {
                    id: button
                    required property string modelData
                    required property int index
                    t: root.t
                    visible: text
                    text: modelData
                    height: 22
                    color: root.c.onSlip
                    font { pixelSize: 16; underline: over.containsMouse }
                    MouseArea {
                        id: over
                        anchors { fill: parent; margins: -7 }
                        enabled: button.index === 0
                        hoverEnabled: true
                        onClicked: root.open = !root.open
                    }
                }
            }
        }
        Rectangle {
            anchors { right: parent.right; rightMargin: 10 }
            y: 12
            width: 42; height: 42
            color: away.containsMouse ? root.c.onSlip : "transparent"
            Picto { anchors.centerIn: parent; path: "M4 4l14 14M18 4l-14 14"; color: away.containsMouse ? root.c.slip : root.c.onSlip }
            MouseArea { id: away; anchors.fill: parent; hoverEnabled: true; onClicked: root.note.drop() }
        }
        NumberAnimation { id: back; target: card; property: "x"; to: 0; duration: 120; easing.type: Easing.OutQuad }
    }
}
