import QtQuick
import qs.services

// One notification. A click does what it offers, or else opens a long one; to the right is away.
Item {
    id: root
    property var t
    property var c
    property bool light: false
    required property var note
    property bool dated: false       // in the list: with the time it came
    property bool open: false
    readonly property bool longer: open || body.truncated || title.truncated

    width: 520
    height: card.height + 26

    Item {
        id: card
        y: 12
        width: 506
        height: 32 + text.height + 26 + (root.note.actions.length ? 40 : 0)

        Rectangle { anchors.fill: parent; color: root.c.card; border { width: 3; color: root.note.critical ? root.c.wound : root.dated && root.note.read ? root.c.edge : root.c.slab } }
        Strip {
            t: root.t; c: root.c; light: root.light
            width: parent.width
            on: !root.dated || !root.note.read || root.note.critical
            mark: root.note.critical ? "!" : "i"
            markGround: root.note.critical ? root.t.dark.wound : on ? "#0a0a08" : c.tile
            markInk: root.note.critical ? "#0a0a08" : on ? c.acc : c.stripText
            name: root.note.app
            note: root.dated ? Qt.formatTime(root.note.at, "hh:mm") : "now"
        }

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
                x: 17; y: 44
                width: card.width - 34
                Mono {
                    id: title
                    t: root.t
                    width: parent.width - 60
                    text: root.note.title
                    color: root.c.fg
                    maximumLineCount: root.open ? 20 : 1
                    wrapMode: root.open ? Text.Wrap : Text.NoWrap
                    font { pixelSize: 17; bold: true }
                }
                Flickable {
                    width: parent.width
                    height: Math.min(contentHeight, 360)
                    contentHeight: body.height
                    clip: contentHeight > height
                    interactive: clip
                    enabled: clip           // else it keeps a click on the text for itself
                    boundsBehavior: Flickable.StopAtBounds
                    Mono {
                        id: body
                        t: root.t
                        width: parent.width
                        height: root.note.body ? implicitHeight : 0
                        topPadding: 3
                        text: root.note.body
                        color: root.c.stripText
                        elide: root.open ? Text.ElideNone : Text.ElideRight
                        maximumLineCount: root.open ? 1000 : 2
                        wrapMode: Text.Wrap
                        lineHeight: 22; lineHeightMode: Text.FixedHeight
                        font.pixelSize: 15
                    }
                }
            }
        }
        Row {
            anchors { right: parent.right; rightMargin: 14; top: parent.top; topMargin: 42 }
            spacing: 14
            Repeater {
                model: [root.longer ? root.open ? "less" : "more" : "", "×"]
                Mono {
                    id: button
                    required property string modelData
                    t: root.t
                    visible: modelData
                    text: modelData
                    color: over.containsMouse ? root.c.accText : root.c.muted
                    font.pixelSize: 15
                    MouseArea { id: over; anchors { fill: parent; margins: -6 } hoverEnabled: true; onClicked: if (button.modelData === "×") root.note.drop(); else root.open = !root.open }
                }
            }
        }
        Row {
            id: actions
            visible: root.note.actions.length > 0
            x: 17
            anchors { bottom: parent.bottom; bottomMargin: 16 }
            spacing: 12
            Repeater {
                model: root.note.actions
                Key { required property var modelData; t: root.t; ink: root.c.fg; size: 15; button: true; text: modelData.text; onClicked: root.note.run(modelData.id) }
            }
        }
        NumberAnimation { id: back; target: card; property: "x"; to: 0; duration: 120; easing.type: Easing.OutQuad }
    }
}
