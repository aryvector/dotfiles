import QtQuick
import qs.services
import "../../services/share.js" as Share

// One notification on paper: who says it, what, and when. A click opens it and it stays in the list, the x takes it out, and so
// does a push to the right.
Item {
    id: root
    required property var k          // the colours of the day
    required property var note
    property bool dated: false       // in the list
    property bool leads: true        // the first one of its program: it has the name and the sign
    property int many: 1             // how many of that program
    property bool open: false
    readonly property var c: k.c
    readonly property bool longer: open || body.truncated || title.truncated
    readonly property bool chosen: dated && Notifs.chosen === note
    readonly property real pad: dated ? 0 : 18

    width: 432
    height: card.height + (dated ? 0 : 8)

    Rectangle {
        id: card
        width: 432
        height: Math.max(text.y + text.height, root.leads ? 66 : 0) + (acts.visible ? 48 : 0) + 14
        color: root.chosen ? root.c.ghost : root.c.bg
        border { width: root.dated ? 0 : 2; color: root.c.fg }
        // A critical one has the red of the window you are in.
        Rectangle { visible: root.note.critical || root.dated && root.leads; width: parent.width; height: root.note.critical ? 4 : 1; color: root.note.critical ? root.c.deep : root.c.fg }

        MouseArea {
            anchors.fill: parent
            drag { target: card; axis: Drag.XAxis; minimumX: 0; filterChildren: true }
            property bool swiped: false
            onPressed: { back.stop(); swiped = false }
            onPositionChanged: if (drag.active) swiped = true
            onReleased: if (card.x > 110) root.note.drop(); else back.start()
            onCanceled: back.start()
            onClicked: {
                if (swiped) return;
                if (root.note.answers || !root.longer) root.note.click(); else root.open = !root.open;
            }

            Emblem { visible: root.leads && !picture.visible; x: root.pad; y: 14; width: 44; height: 44; k: root.k; paper: true; app: root.note.who }
            Image { id: picture; visible: root.note.picture && status === Image.Ready; x: root.pad; y: 14; width: 48; height: 48; source: root.note.picture; sourceSize.width: 96; fillMode: Image.PreserveAspectCrop; asynchronous: true; cache: false }
            Column {
                id: text
                x: root.pad + 60; y: 10
                width: card.width - x - root.pad
                Mono {
                    k: root.k
                    width: parent.width - buttons.width - 10
                    height: 24
                    verticalAlignment: Text.AlignVCenter
                    text: (root.dated && !root.leads ? "" : root.note.app.toLowerCase() + (root.many > 1 ? " · " + root.many : "") + " · ") + root.note.when
                    color: root.c.muted
                    font.pixelSize: 14
                }
                Mono {
                    id: title
                    k: root.k
                    width: parent.width
                    text: root.note.title
                    maximumLineCount: root.open ? 6 : 1
                    wrapMode: root.open ? Text.Wrap : Text.NoWrap
                    font.bold: root.note.critical || !root.note.read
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
                        width: parent.width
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

        Row {
            id: acts
            readonly property real most: Share.most(acts, text.width)
            visible: root.note.actions.length > 0
            anchors { left: parent.left; leftMargin: text.x; bottom: parent.bottom; bottomMargin: 14 }
            spacing: 8
            Repeater {
                model: root.note.actions
                Btn {
                    width: Math.min(implicitWidth, acts.most)
                    required property var modelData
                    required property int index
                    k: root.k
                    on: index === 0
                    text: modelData.text
                    onClicked: root.note.run(modelData.id)
                }
            }
        }

        Row {
            id: buttons
            anchors { right: parent.right; rightMargin: root.pad ? 8 : 0 }
            y: 7
            height: 30
            spacing: 8
            Wait { visible: !root.dated; k: root.k; anchors.verticalCenter: parent.verticalCenter; text: root.note.critical ? "now" : "waiting" }
            Mono {
                visible: root.longer
                k: root.k
                anchors.verticalCenter: parent.verticalCenter
                text: root.open ? "less" : "more"
                font { underline: fold.containsMouse; pixelSize: 14 }
                MouseArea { id: fold; anchors { fill: parent; margins: -7 } hoverEnabled: true; onClicked: root.open = !root.open }
            }
            Rectangle {
                width: 30; height: 30
                color: drop.containsMouse ? root.c.fg : "transparent"
                Mono { k: root.k; anchors.centerIn: parent; text: "×"; color: drop.containsMouse ? root.c.bg : root.c.fg; font { pixelSize: 24; bold: true } }
                MouseArea { id: drop; anchors.fill: parent; hoverEnabled: true; onClicked: root.note.drop() }
            }
        }
        NumberAnimation { id: back; target: card; property: "x"; to: 0; duration: 120; easing.type: Easing.OutQuad }
    }
}
