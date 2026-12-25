import QtQuick
import qs.services

// One notification. A click does what it offers, or else opens a long one; to the right is away.
Item {
    id: root
    required property var k
    required property var note
    property bool dated: false       // in the list: with the time it came
    property bool open: false
    readonly property var c: k.c
    readonly property bool longer: open || body.truncated || title.truncated
    readonly property color ink: note.critical ? c.warn : c.acc

    width: 520
    height: card.height + 12

    Rectangle {
        id: card
        width: 520
        height: text.y + text.height + (acts.visible ? 46 : 0) + 16
        color: root.c.bg
        border { width: 1; color: root.note.critical ? root.c.warn : root.dated ? root.c.line : root.c.edge }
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
                if (root.note.answers) return root.note.run("default");
                if (root.longer) root.open = !root.open; else root.note.drop();
            }

            Column {
                id: text
                x: 22; y: 12
                width: card.width - x - 20
                spacing: 5
                Row {
                    spacing: 10
                    Jp { k: root.k; visible: root.note.critical; text: "警告"; color: root.c.warn; anchors.verticalCenter: parent.verticalCenter }
                    Mono {
                        id: title
                        k: root.k
                        width: Math.min(implicitWidth, buttons.x - 34 - x)
                        text: root.note.title
                        color: root.note.critical ? root.c.warn : root.c.fg
                        maximumLineCount: root.open ? 6 : 1
                        wrapMode: root.open ? Text.Wrap : Text.NoWrap
                        font.bold: true
                    }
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
                        width: parent.width - (root.single ? one.width + 16 : 0)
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

        Btn {
            id: one
            visible: root.single
            anchors { right: parent.right; rightMargin: 18; top: parent.top; topMargin: 42 }
            k: root.k
            warn: root.note.critical
            on: true
            text: root.note.actions[0]?.text.toLowerCase() ?? ""
            onClicked: root.note.run(root.note.actions[0].id)
        }
        Row {
            id: acts
            visible: root.note.actions.length > 1
            anchors { left: parent.left; leftMargin: 22; bottom: parent.bottom; bottomMargin: 16 }
            spacing: 10
            Repeater {
                model: root.note.actions
                Btn {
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
            anchors { right: parent.right; rightMargin: 22 }
            y: 12
            spacing: 14
            Mono { k: root.k; text: root.note.app.toLowerCase() + (root.dated ? " · " + Qt.formatTime(root.note.at, "hh:mm") : ""); color: root.c.muted; font.pixelSize: 14; width: Math.min(implicitWidth, 220) }
            Repeater {
                model: [root.longer ? root.open ? "less" : "more" : "", "×"]
                Mono {
                    id: button
                    required property string modelData
                    k: root.k
                    visible: modelData
                    text: modelData
                    color: over.containsMouse ? root.c.accText : root.c.fg
                    font.pixelSize: 14
                    MouseArea {
                        id: over
                        anchors { fill: parent; margins: -7 }
                        hoverEnabled: true
                        onClicked: if (button.modelData === "×") root.note.drop(); else root.open = !root.open
                    }
                }
            }
        }
        NumberAnimation { id: back; target: card; property: "x"; to: 0; duration: 120; easing.type: Easing.OutQuad }
    }
    readonly property bool single: note.actions.length === 1
}
