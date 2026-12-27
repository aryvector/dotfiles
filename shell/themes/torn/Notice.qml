import QtQuick
import qs.services
import "../../services/share.js" as Share

// One notification: a plate that slid in at the edge, with the name of its program. A click does what it offers or opens a
// long one, and it stays in the list. The x takes it out, and so does a push to the right.
Item {
    id: root
    property var t
    property var c
    property bool light: false
    required property var note
    property bool dated: false       // in the list
    property bool leads: true        // the first one of its program: it has the name and the sign
    property int many: 1             // how many of that program
    property bool open: false
    readonly property bool longer: open || body.truncated || title.truncated
    readonly property bool old: dated && note.read && !note.critical
    readonly property bool chosen: dated && Notifs.chosen === note
    readonly property color edge: note.critical ? t.dark.hot : chosen ? c.acid : old ? c.rim : c.plate

    width: 600
    height: card.height + 26

    Item {
        id: card
        x: 3; y: 13
        width: 583
        height: 44 + Math.max(text.height, picture.visible ? 64 : 0) + 22 + (root.note.actions.length ? 46 : 0) + (root.note.critical ? 8 : 0)

        Rectangle { x: 7; y: 7; width: parent.width + 6; height: parent.height + 6; color: root.note.critical ? root.t.dark.void : root.light ? root.c.cut : "#000000" }
        Rectangle { x: -3; y: -3; width: parent.width + 6; height: parent.height + 6; color: root.edge }
        Slab { t: root.t; c: root.c; anchors.fill: parent }
        Rectangle { width: parent.width; height: 44; color: root.old && !root.chosen ? "transparent" : root.edge }
        Rip { t: root.t; dark: root.light; x: -3; y: -9; width: parent.width - 34; from: 1500; row: 6 }
        // Something serious stands on the wound.
        Rectangle { visible: root.note.critical; y: parent.height - 8; width: parent.width; height: 8; color: root.t.dark.hot }

        readonly property color head: root.note.critical || root.chosen && !root.light ? "#000000" : root.chosen ? "#ffffff" : root.old ? root.c.onTape : root.c.onPlate
        Row {
            x: 12
            height: 44
            spacing: 10
            Emblem { t: root.t; app: root.note.who; visible: root.leads; on: root.chosen ? !root.light : root.old ? root.light : root.note.critical || !root.light; anchors.verticalCenter: parent.verticalCenter }
            Dot { t: root.t; height: 44; visible: root.leads; width: Math.min(implicitWidth, 300); text: root.note.app || "somebody"; color: card.head; font.pixelSize: 32 }
            Dot { t: root.t; height: 44; visible: root.many > 1; text: "· " + root.many; color: card.head }
        }
        Dot { t: root.t; anchors { right: parent.right; rightMargin: 58 } height: 44; text: root.note.when; color: root.note.critical || root.chosen ? card.head : root.old ? root.c.grey : root.c.onPlateSub; font.pixelSize: 22 }
        Rectangle {
            anchors.right: parent.right
            z: 1
            width: 44; height: 44
            color: drop.containsMouse ? root.t.dark.void : "transparent"
            Dot { t: root.t; width: 44; height: 42; horizontalAlignment: Text.AlignHCenter; text: "×"; color: drop.containsMouse ? "#ffffff" : card.head; font.pixelSize: 40 }
            MouseArea { id: drop; anchors.fill: parent; hoverEnabled: true; onClicked: root.note.drop() }
        }

        MouseArea {
            anchors.fill: parent
            drag { target: card; axis: Drag.XAxis; minimumX: 3; filterChildren: true }
            property bool swiped: false
            onPressed: { back.stop(); swiped = false }
            onPositionChanged: if (drag.active) swiped = true
            onReleased: if (card.x > 130) root.note.drop(); else back.start()
            onCanceled: back.start()
            onClicked: {
                if (swiped) return;
                if (root.note.answers || !root.longer) root.note.click(); else root.open = !root.open;
            }
            Image { id: picture; visible: root.note.picture && status === Image.Ready; x: 14; y: 56; width: 64; height: 64; source: root.note.picture; sourceSize.width: 128; fillMode: Image.PreserveAspectCrop; asynchronous: true; cache: false }
            Column {
                id: text
                x: picture.visible ? 94 : 14; y: 54
                width: card.width - x - 14
                Dot {
                    id: title
                    t: root.t
                    width: parent.width - (fold.visible ? 64 : 0)
                    text: root.note.title
                    color: root.c.onTape
                    maximumLineCount: root.open ? 20 : 1
                    wrapMode: root.open ? Text.Wrap : Text.NoWrap
                    lineHeight: 32; lineHeightMode: Text.FixedHeight
                }
                Flickable {
                    width: parent.width
                    height: Math.min(contentHeight, 360)
                    contentHeight: body.height
                    clip: contentHeight > height
                    interactive: clip
                    enabled: clip           // else it keeps a click on the text for itself
                    boundsBehavior: Flickable.StopAtBounds
                    Dot {
                        id: body
                        t: root.t
                        width: parent.width
                        height: root.note.body ? implicitHeight : 0
                        text: root.note.body
                        color: root.c.grey
                        elide: root.open ? Text.ElideNone : Text.ElideRight
                        maximumLineCount: root.open ? 1000 : 2
                        wrapMode: Text.Wrap
                        lineHeight: 28; lineHeightMode: Text.FixedHeight
                        font.pixelSize: 22
                    }
                }
            }
        }
        Dot {
            id: fold
            t: root.t
            visible: root.longer
            anchors { right: parent.right; rightMargin: 14; top: parent.top; topMargin: 54 }
            height: 32
            text: root.open ? "less" : "more"
            color: over.containsMouse ? root.c.onTape : root.c.grey
            font.pixelSize: 22
            MouseArea { id: over; anchors { fill: parent; margins: -6 } hoverEnabled: true; onClicked: root.open = !root.open }
        }
        Row {
            id: acts
            readonly property real most: Share.most(acts, card.width - 28)
            visible: root.note.actions.length > 0
            x: 14
            anchors { bottom: parent.bottom; bottomMargin: root.note.critical ? 20 : 12 }
            spacing: 14
            Repeater {
                model: root.note.actions
                Key { required property var modelData; width: Math.min(implicitWidth, acts.most); t: root.t; ink: root.c.onTape; back: root.c.tape; size: 22; button: true; text: modelData.text; onClicked: root.note.run(modelData.id) }
            }
        }
        NumberAnimation { id: back; target: card; property: "x"; to: 3; duration: 120; easing.type: Easing.OutQuad }
    }
}
