import QtQuick
import qs.services

// One notification as a speech balloon. A click does what it offers, or else opens a long one; to the right is away.
Item {
    id: root
    required property var s
    required property var note
    property bool dated: false       // in the list: with the time it came
    property bool open: false
    property bool tail: false        // the newest one points at the bell
    readonly property bool longer: open || body.truncated || title.truncated

    height: card.height + (tail ? 44 : 14)

    // Of the card, and once more over the text: a Flickable keeps a press from what is under it.
    component Area: MouseArea {
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        drag { target: card; axis: Drag.XAxis; minimumX: 0 }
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
    }
    Item {
        id: card
        y: root.tail ? 38 : 7
        width: root.width
        height: Math.max(root.open ? 0 : 128, words.height + (root.open ? 56 : 44))

        Balloon {
            anchors { fill: parent; margins: 6 }
            s: root.s
            round: root.open || words.height > 130 ? 6 : 3.4
            tip: root.tail ? Qt.point(width - 167, -34) : null
        }
        Rectangle {
            visible: root.note.critical
            anchors { left: parent.left; leftMargin: 22; verticalCenter: parent.verticalCenter }
            width: 10; height: parent.height * 0.42
            color: root.s.black
        }
        Area { anchors.fill: parent }
        Column {
            id: words
            x: 52
            anchors.verticalCenter: parent.verticalCenter
            width: card.width - 104
            spacing: 2
            Item {
                width: parent.width; height: 22
                Mono {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: Math.min(implicitWidth, parent.width - 190)
                    s: root.s
                    color: root.s.black
                    font { pixelSize: 15; bold: true; letterSpacing: 0.9 }
                    text: "// " + root.note.app.toLowerCase() + (root.note.critical ? " · urgent" : "") + (root.dated ? " · " + Qt.formatTime(root.note.at, "hh:mm") : "")
                }
                Row {
                    anchors { right: parent.right; rightMargin: root.open ? 0 : 14 }
                    spacing: 14
                    Repeater {
                        model: [root.longer ? root.open ? "less" : "more" : "", "×"]
                        Mono {
                            id: button
                            required property string modelData
                            visible: modelData
                            s: root.s
                            color: over.containsMouse ? root.s.black : "#55534e"
                            font { pixelSize: modelData === "×" ? 20 : 15; bold: true; underline: over.containsMouse }
                            height: 22
                            verticalAlignment: Text.AlignVCenter
                            text: modelData
                            MouseArea {
                                id: over
                                anchors { fill: parent; margins: -7 }
                                hoverEnabled: true
                                onClicked: if (button.modelData === "×") root.note.drop(); else root.open = !root.open
                            }
                        }
                    }
                }
            }
            Serif {
                id: title
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                s: root.s
                color: root.s.black
                font.pixelSize: 26
                maximumLineCount: root.open ? 8 : 1
                wrapMode: root.open ? Text.Wrap : Text.NoWrap
                text: root.note.title
            }
            Flickable {
                width: parent.width
                height: Math.min(contentHeight, 360)
                contentHeight: body.height
                clip: contentHeight > height
                interactive: clip
                boundsBehavior: Flickable.StopAtBounds
                Area { anchors.fill: parent }
                Serif {
                    id: body
                    width: parent.width
                    height: root.note.body ? implicitHeight : 0
                    horizontalAlignment: root.open ? Text.AlignLeft : Text.AlignHCenter
                    s: root.s
                    color: "#3a3936"
                    font.pixelSize: 20
                    elide: root.open ? Text.ElideNone : Text.ElideRight
                    maximumLineCount: root.open ? 1000 : 2
                    wrapMode: Text.Wrap
                    text: root.note.body
                }
            }
            Row {
                visible: root.note.actions.length > 0
                anchors.horizontalCenter: parent.horizontalCenter
                topPadding: 6
                spacing: 10
                Repeater {
                    model: root.note.actions
                    Key {
                        required property var modelData
                        s: root.s
                        ink: root.s.black
                        text: modelData.text
                        button: true
                        onClicked: root.note.run(modelData.id)
                    }
                }
            }
        }
        NumberAnimation { id: back; target: card; property: "x"; to: 0; duration: 120; easing.type: Easing.OutQuad }
    }
}
