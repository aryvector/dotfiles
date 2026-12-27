import QtQuick
import qs.services
import "../../services/share.js" as Share

// One notification. A click opens it and it stays in the list, a long one unfolds first; the x, a right click or a push to
// the right takes it out.
Item {
    id: root
    required property var t
    required property var note
    property bool dated: false       // in the list, under the name of its program: only the time it came
    property bool open: false
    readonly property var c: t.now
    readonly property bool chosen: Notifs.chosen === note
    readonly property bool longer: open || body.truncated || title.truncated
    // The plate leans more to the side the higher it gets, so an open one has less room for text.
    readonly property real inset: (open ? 84 : 44) + 72
    readonly property bool below: note.actions.length > 1 || open && note.actions.length > 0

    width: 520
    height: card.height + (dated ? 26 : 48)

    Item {
        id: card
        y: root.dated ? 2 : 22
        width: 520
        height: Math.max(112, 38 + text.height + (root.below ? 40 : 0) + 24)

        Plate { anchors.fill: parent; t: root.t; edge: root.note.critical || root.chosen ? root.c.accText : root.c.fg }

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
                if (!root.note.answers && root.longer) return root.open = !root.open;
                root.note.click();
            }

            Column {
                id: text
                x: root.inset; y: 38
                width: card.width - x - (root.open ? x - 72 : single.visible ? single.width + 60 : 40)
                Text {
                    id: title
                    width: parent.width
                    text: root.note.title
                    textFormat: Text.PlainText
                    color: root.c.fg
                    elide: Text.ElideRight
                    wrapMode: root.open ? Text.Wrap : Text.NoWrap
                    lineHeight: 24; lineHeightMode: Text.FixedHeight
                    font { family: root.t.fonts.mono; pixelSize: 16 }
                }
                Flickable {
                    width: parent.width
                    height: Math.min(contentHeight, 360)
                    contentHeight: body.height
                    clip: contentHeight > height
                    interactive: clip
                    boundsBehavior: Flickable.StopAtBounds
                    // A Flickable keeps a press from what is under it. The area around the card hears of this one, and counts the click.
                    MouseArea { anchors.fill: parent; acceptedButtons: area.acceptedButtons }
                    Text {
                        id: body
                        width: parent.width
                        height: root.note.body ? implicitHeight : 0
                        topPadding: 2
                        text: root.note.body
                        textFormat: Text.PlainText
                        color: root.c.muted
                        elide: root.open ? Text.ElideNone : Text.ElideRight
                        maximumLineCount: root.open ? 1000 : 2
                        wrapMode: Text.Wrap
                        lineHeight: 24; lineHeightMode: Text.FixedHeight
                        font { family: root.t.fonts.mono; pixelSize: 14 }
                    }
                }
            }
        }

        Row {
            id: single
            visible: !root.below && root.note.actions.length > 0
            anchors { right: parent.right; rightMargin: 36; top: parent.top; topMargin: 52 }
            Repeater { model: root.below ? [] : root.note.actions; delegate: action }
        }
        Row {
            id: under
            readonly property real most: Share.most(under, card.width - x - 28)
            visible: root.below
            x: root.inset - 10
            anchors { bottom: parent.bottom; bottomMargin: 20 }
            spacing: 12
            Repeater { model: root.below ? root.note.actions : []; delegate: action }
        }
        Component {
            id: action
            Chip {
                required property var modelData
                t: root.t
                key: modelData.text
                most: root.below ? under.most : 200
                button: true
                onClicked: root.note.run(modelData.id)
            }
        }

        Row {
            anchors { right: parent.right; rightMargin: 14; top: parent.top; topMargin: 8 }
            spacing: 10
            Text {
                height: 30
                verticalAlignment: Text.AlignVCenter
                text: (root.note.critical ? "urgent · " : "") + (root.dated ? Settings.time(root.note.at) : root.note.when)
                color: root.note.critical ? root.c.accText : root.c.muted
                font { family: root.t.fonts.mono; pixelSize: 14 }
            }
            Repeater {
                model: [root.longer ? root.open ? "less" : "more" : "", "×"]
                Slant {
                    id: button
                    required property string modelData
                    visible: modelData
                    width: Math.max(32, sign.implicitWidth + 20); height: 30
                    Rectangle { anchors.fill: parent; antialiasing: true; color: over.containsMouse ? root.c.acc : "transparent"; border { width: over.containsMouse ? 0 : 2; color: root.c.muted } }
                    Mono { id: sign; t: root.t; up: true; anchors.centerIn: parent; text: button.modelData; color: over.containsMouse ? root.c.black : root.c.fg; font { pixelSize: button.modelData === "×" ? 22 : 14; bold: true } }
                    MouseArea {
                        id: over
                        anchors { fill: parent; margins: -4 }
                        hoverEnabled: true
                        onClicked: if (button.modelData === "×") root.note.drop(); else root.open = !root.open
                    }
                }
            }
        }

        // Who says it, or the picture that came with it.
        Item {
            x: root.inset - 68
            y: (Math.min(112, card.height) - height) / 2 + 8
            width: 54; height: 54
            Emblem { visible: image.status !== Image.Ready; anchors.fill: parent; t: root.t; app: root.note.who }
            Rectangle {
                visible: image.status === Image.Ready
                anchors.fill: parent
                color: root.c.card
                border { width: 2; color: root.c.fg }
                Image { id: image; anchors { fill: parent; margins: 2 } source: root.note.picture; sourceSize: Qt.size(162, 162); fillMode: Image.PreserveAspectCrop; asynchronous: true; cache: false }
            }
        }

        Label { visible: !root.dated; x: 4; y: -22; t: root.t; text: root.note.app; japanese: "お知らせ" }

        NumberAnimation { id: back; target: card; property: "x"; to: 0; duration: 120; easing.type: Easing.OutQuad }
    }
}
