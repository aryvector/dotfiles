import QtQuick
import qs.services

// One notification. A click does what it offers, or else opens a long one; to the right is away.
Item {
    id: root
    required property var t
    required property var note
    property bool dated: false       // in the list: with the time it came
    property bool open: false
    readonly property var c: t.dark
    readonly property bool longer: open || body.truncated || title.truncated
    // The plate leans more to the side the higher it gets, so an open one has less room for text.
    readonly property real inset: open ? 84 : 44
    readonly property bool below: note.actions.length > 1 || open && note.actions.length > 0

    width: 520
    height: card.height + 48

    Item {
        id: card
        y: 22
        width: 520
        height: Math.max(112, 30 + text.height + (root.below ? 40 : 0) + 24)

        Plate { anchors.fill: parent; t: root.t; edge: root.note.critical ? root.c.acc : root.c.fg }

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
                if (root.note.answers) return root.note.run("default");
                if (root.longer) root.open = !root.open; else root.note.drop();
            }

            Column {
                id: text
                x: root.inset; y: 30
                width: card.width - x - (root.open ? x : single.visible ? single.width + 60 : 60)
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
            anchors { right: parent.right; rightMargin: 36; top: parent.top; topMargin: 44 }
            Repeater { model: root.below ? [] : root.note.actions; delegate: action }
        }
        Row {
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
                button: true
                onClicked: root.note.run(modelData.id)
            }
        }

        Row {
            anchors { right: parent.right; rightMargin: 14; top: parent.top; topMargin: 8 }
            spacing: 12
            Text {
                visible: root.dated
                text: Qt.formatTime(root.note.at, "hh:mm")
                color: root.c.muted
                font { family: root.t.fonts.mono; pixelSize: 14 }
            }
            Repeater {
                model: [root.longer ? root.open ? "less" : "more" : "", "×"]
                Text {
                    id: button
                    required property string modelData
                    visible: modelData
                    text: modelData
                    color: over.containsMouse ? root.c.acc : root.c.muted
                    font { family: root.t.fonts.mono; pixelSize: 14 }
                    MouseArea {
                        id: over
                        anchors { fill: parent; margins: -6 }
                        hoverEnabled: true
                        onClicked: if (button.modelData === "×") root.note.drop(); else root.open = !root.open
                    }
                }
            }
        }

        Label { x: 4; y: -22; t: root.t; text: root.note.app; japanese: "お知らせ" }

        NumberAnimation { id: back; target: card; property: "x"; to: 0; duration: 120; easing.type: Easing.OutQuad }
    }
}
