import QtQuick
import qs.services

// One notification on paper. A click does what it offers, or else opens a long one; to the right is away.
Item {
    id: root
    required property var k          // the colours of the day
    required property var note
    property bool dated: false       // in the list: with the time it came
    property bool open: false
    readonly property var c: k.c
    readonly property bool longer: open || body.truncated || title.truncated
    readonly property real pad: dated ? 0 : 18

    width: 432
    height: card.height + (dated ? 0 : 8)

    Rectangle {
        id: card
        width: 432
        height: Math.max(text.y + text.height, 58, root.single ? one.y + one.height : 0) + (acts.visible ? 48 : 0) + 14
        color: root.c.bg
        // A critical one has the red of the window you are in.
        Rectangle { visible: root.note.critical || root.dated; width: parent.width; height: root.note.critical ? 4 : 1; color: root.note.critical ? root.c.deep : root.c.fg }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            drag { target: card; axis: Drag.XAxis; minimumX: 0; filterChildren: true }
            property bool swiped: false
            onPressed: { back.stop(); swiped = false }
            onPositionChanged: if (drag.active) swiped = true
            onReleased: if (card.x > 110) root.note.drop(); else back.start()
            onCanceled: back.start()
            onClicked: event => {
                if (swiped) return;
                if (event.button === Qt.RightButton) return root.note.drop();
                if (root.note.answers) return root.note.run("default");
                if (root.longer) root.open = !root.open; else root.note.drop();
            }

            Emblem { x: root.pad; y: 14; width: 44; height: 44; k: root.k; paper: true; app: Object.assign({ icon: "", emblem: "" }, Apps.known.map(a => a[0].test(root.note.app) ? { emblem: a[1], name: a[2] } : null).find(Boolean) ?? { name: root.note.app }) }
            Column {
                id: text
                x: root.pad + 60; y: 13
                width: card.width - x - root.pad
                spacing: 1
                Mono {
                    id: title
                    k: root.k
                    width: Math.min(implicitWidth, parent.width - buttons.width - 14)
                    text: root.note.title
                    maximumLineCount: root.open ? 6 : 1
                    wrapMode: root.open ? Text.Wrap : Text.NoWrap
                    font.bold: root.note.critical
                    lineHeight: 23; lineHeightMode: Text.FixedHeight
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
                        width: parent.width - (root.single ? one.width + 14 : 0)
                        text: root.note.body
                        textFormat: Text.PlainText
                        color: root.c.muted
                        elide: root.open ? Text.ElideNone : Text.ElideRight
                        maximumLineCount: root.open ? 1000 : 3
                        wrapMode: Text.Wrap
                        lineHeight: 23; lineHeightMode: Text.FixedHeight
                        font { family: root.k.fonts.mono; pixelSize: 15 }
                    }
                }
            }
        }

        Btn {
            id: one
            visible: root.single
            anchors { right: parent.right; rightMargin: root.pad; top: parent.top; topMargin: 42 }
            k: root.k
            text: root.note.actions[0]?.text.toLowerCase() ?? ""
            onClicked: root.note.run(root.note.actions[0].id)
        }
        Row {
            id: acts
            visible: root.note.actions.length > 1
            anchors { left: parent.left; leftMargin: text.x; bottom: parent.bottom; bottomMargin: 14 }
            spacing: 8
            Repeater {
                model: root.note.actions
                Btn {
                    required property var modelData
                    required property int index
                    k: root.k
                    on: index === 0
                    text: modelData.text.toLowerCase()
                    onClicked: root.note.run(modelData.id)
                }
            }
        }

        Row {
            id: buttons
            anchors { right: parent.right; rightMargin: root.pad }
            y: 14
            spacing: 12
            Wait { visible: !root.dated; k: root.k; text: root.note.critical ? "now" : "waiting" }
            Mono { visible: root.dated; k: root.k; text: Qt.formatTime(root.note.at, "hh:mm"); color: root.c.muted; font.pixelSize: 14 }
            Repeater {
                model: [root.longer ? root.open ? "less" : "more" : "", "×"]
                Mono {
                    id: button
                    required property string modelData
                    k: root.k
                    visible: modelData
                    text: modelData
                    font { underline: over.containsMouse; pixelSize: 14 }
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
