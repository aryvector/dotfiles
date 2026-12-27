import QtQuick
import qs.services
import "../../services/share.js" as Share

// One notification, in the strip of a window with the name of its program. A click does what it offers or opens a long one,
// and it stays in the list. The x takes it out, and so does a push to the right.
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
    readonly property bool lit: !dated || !note.read || note.critical
    readonly property bool chosen: dated && Notifs.chosen === note
    readonly property bool signed: leads || picture.visible

    width: 520
    height: card.height + (dated ? 10 : 14)

    Item {
        id: card
        width: 506
        height: 32 + Math.max(text.height + 26, root.signed ? 72 : 0) + (root.note.actions.length ? 44 : 0)

        Rectangle { visible: root.chosen; anchors { fill: parent; margins: -6 } color: root.c.accText }
        Rectangle { anchors.fill: parent; color: root.c.card; border { width: 3; color: root.note.critical ? root.c.wound : root.lit ? root.c.slab : root.c.edge } }
        Strip {
            t: root.t; c: root.c; light: root.light
            width: parent.width - 36
            on: root.lit
            mark: root.note.critical ? "!" : "i"
            markGround: root.note.critical ? root.t.dark.wound : on ? "#0a0a08" : c.tile
            markInk: root.note.critical ? "#0a0a08" : on ? c.acc : c.stripText
            name: root.leads ? root.note.app : ""
            title: root.many > 1 ? root.many + " of them" : ""
            note: root.note.when
        }
        Rectangle {
            x: parent.width - 36
            width: 36; height: 32
            z: 1
            color: drop.containsMouse ? root.c.acc : root.lit ? root.c.slab : root.c.tile
            Mono { t: root.t; anchors.centerIn: parent; text: "×"; color: drop.containsMouse ? "#0a0a08" : root.lit ? root.c.onSlab : root.c.stripText; font { pixelSize: 26; bold: true } }
            MouseArea { id: drop; anchors.fill: parent; hoverEnabled: true; onClicked: root.note.drop() }
        }

        MouseArea {
            anchors.fill: parent
            drag { target: card; axis: Drag.XAxis; minimumX: 0; filterChildren: true }
            property bool swiped: false
            onPressed: { back.stop(); swiped = false }
            onPositionChanged: if (drag.active) swiped = true
            onReleased: if (card.x > 130) root.note.drop(); else back.start()
            onCanceled: back.start()
            onClicked: {
                if (swiped) return;
                if (root.note.answers || !root.longer) root.note.click(); else root.open = !root.open;
            }
            Emblem { visible: root.leads && !picture.visible; t: root.t; x: 17; y: 44; width: 48; height: 48; app: root.note.who }
            Image { id: picture; visible: root.note.picture && status === Image.Ready; x: 17; y: 44; width: 48; height: 48; source: root.note.picture; sourceSize.width: 96; fillMode: Image.PreserveAspectCrop; asynchronous: true; cache: false }
            Column {
                id: text
                x: 80; y: 44
                width: card.width - x - 17
                Mono {
                    id: title
                    t: root.t
                    width: parent.width - (fold.visible ? 56 : 0)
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
        Mono {
            id: fold
            t: root.t
            visible: root.longer
            anchors { right: parent.right; rightMargin: 14; top: parent.top; topMargin: 42 }
            text: root.open ? "less" : "more"
            color: over.containsMouse ? root.c.accText : root.c.muted
            font.pixelSize: 15
            MouseArea { id: over; anchors { fill: parent; margins: -6 } hoverEnabled: true; onClicked: root.open = !root.open }
        }
        Row {
            id: buttons
            readonly property real most: Share.most(buttons, card.width - x - 16)
            visible: root.note.actions.length > 0
            x: 80
            anchors { bottom: parent.bottom; bottomMargin: 14 }
            spacing: 12
            Repeater {
                model: root.note.actions
                Key { required property var modelData; width: Math.min(implicitWidth, buttons.most); t: root.t; ink: root.c.fg; size: 17; button: true; text: modelData.text; onClicked: root.note.run(modelData.id) }
            }
        }
        NumberAnimation { id: back; target: card; property: "x"; to: 0; duration: 120; easing.type: Easing.OutQuad }
    }
}
