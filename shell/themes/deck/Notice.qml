import QtQuick
import qs.services
import "../../services/share.js" as Share

// One notification: who it is from, when it came and what it says. A click does what it offers, or else opens a long one; the x
// and a pull to the right are away.
Item {
    id: root
    required property var k
    required property var note
    property bool dated: false       // in the list, not over the windows
    property bool chosen: false      // by the keyboard
    property bool open: false
    readonly property var c: k.c
    readonly property bool longer: open || body.truncated || title.truncated
    readonly property color ink: note.critical ? c.warn : c.acc

    width: 520
    height: card.height + 12

    Rectangle {
        id: card
        width: 520
        height: Math.max(text.y + text.height, picture.visible ? picture.y + picture.height : 0) + (acts.visible ? 46 : 0) + 16
        color: root.chosen ? root.c.lit : root.c.bg
        border { width: 1; color: root.note.critical ? root.c.warn : root.chosen ? root.c.acc : root.dated ? root.c.line : root.c.edge }
        Rectangle { width: 4; height: parent.height; color: root.ink }

        MouseArea {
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

            Row {
                x: 20; y: 8
                height: 28
                spacing: 10
                Emblem { k: root.k; app: root.note.who; width: 24; height: 24; anchors.verticalCenter: parent.verticalCenter }
                Jp { k: root.k; visible: root.note.critical; text: "警告"; color: root.c.warn; anchors.verticalCenter: parent.verticalCenter }
                Mono { k: root.k; anchors.verticalCenter: parent.verticalCenter; text: root.note.app.toLowerCase(); color: root.c.muted; font.pixelSize: 14; width: Math.min(implicitWidth, buttons.x - x - 40) }
            }
            Image {
                id: picture
                visible: status === Image.Ready
                anchors { right: parent.right; rightMargin: 18 }
                y: 44
                width: 72; height: 72
                source: root.note.picture
                sourceSize: Qt.size(144, 144)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                Rectangle { anchors.fill: parent; color: "transparent"; border { width: 1; color: root.c.edge } }
            }
            Column {
                id: text
                x: 22; y: 42
                width: card.width - x - (picture.visible ? 108 : 20)
                spacing: 3
                Mono {
                    id: title
                    k: root.k
                    width: parent.width
                    text: root.note.title
                    color: root.note.critical ? root.c.warn : root.c.fg
                    maximumLineCount: root.open ? 6 : 1
                    wrapMode: root.open ? Text.Wrap : Text.NoWrap
                    font { bold: true; pixelSize: 16 }
                }
                Flickable {
                    width: parent.width
                    height: Math.min(contentHeight, 380)
                    visible: root.note.body
                    contentHeight: body.height
                    clip: contentHeight > height
                    enabled: clip       // else it would keep the clicks
                    boundsBehavior: Flickable.StopAtBounds
                    Text {
                        id: body
                        width: parent.width
                        text: root.note.body
                        textFormat: Text.PlainText
                        color: root.c.fg
                        elide: root.open ? Text.ElideNone : Text.ElideRight
                        maximumLineCount: root.open ? 1000 : 3
                        wrapMode: Text.Wrap
                        lineHeight: 24; lineHeightMode: Text.FixedHeight
                        font { family: root.k.fonts.serif; pixelSize: 17 }
                    }
                }
            }
        }

        Row {
            id: acts
            readonly property real most: Share.most(acts, card.width - 44)
            visible: root.note.actions.length > 0
            anchors { left: parent.left; leftMargin: 22; bottom: parent.bottom; bottomMargin: 16 }
            spacing: 10
            Repeater {
                model: root.note.actions
                Btn {
                    width: Math.min(implicitWidth, acts.most)
                    required property var modelData
                    required property int index
                    k: root.k
                    warn: root.note.critical
                    on: index === 0
                    text: modelData.text.toLowerCase()
                    onClicked: root.note.run(modelData.id)
                }
            }
        }

        Row {
            id: buttons
            anchors { right: parent.right; rightMargin: 8 }
            y: 8
            height: 28
            spacing: 14
            Mono { k: root.k; anchors.verticalCenter: parent.verticalCenter; text: root.note.when; color: root.c.muted; font.pixelSize: 14 }
            Mono {
                k: root.k
                visible: root.longer
                anchors.verticalCenter: parent.verticalCenter
                text: root.open ? "less" : "more"
                color: more.containsMouse ? root.c.accText : root.c.fg
                font.pixelSize: 14
                MouseArea { id: more; anchors { fill: parent; margins: -7 } hoverEnabled: true; onClicked: root.open = !root.open }
            }
            Rectangle {
                width: 32; height: 28
                color: away.containsMouse ? root.ink : "transparent"
                border { width: 1; color: away.containsMouse ? root.ink : root.c.line }
                Mono { k: root.k; anchors.centerIn: parent; text: "×"; font { pixelSize: 20; bold: true } color: !away.containsMouse ? root.c.fg : root.note.critical ? root.c.onWarn : root.c.onAcc }
                MouseArea { id: away; anchors { fill: parent; margins: -4 } hoverEnabled: true; onClicked: root.note.drop() }
            }
        }
        NumberAnimation { id: back; target: card; property: "x"; to: 0; duration: 120; easing.type: Easing.OutQuad }
    }
}
