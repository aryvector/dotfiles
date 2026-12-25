import QtQuick
import qs.services

// One notification: a plate that slid in at the edge. A click does what it offers, or else opens a long one; to the right is away.
Item {
    id: root
    property var t
    property var c
    property bool light: false
    required property var note
    property bool dated: false       // in the list: with the time it came
    property bool open: false
    readonly property bool longer: open || body.truncated || title.truncated
    readonly property bool old: dated && note.read && !note.critical
    readonly property color edge: note.critical ? t.dark.hot : old ? c.rim : c.plate

    width: 600
    height: card.height + 26

    Item {
        id: card
        x: 3; y: 13
        width: 583
        height: 44 + text.height + 22 + (root.note.actions.length ? 46 : 0) + (root.note.critical ? 8 : 0)

        Rectangle { x: 7; y: 7; width: parent.width + 6; height: parent.height + 6; color: root.note.critical ? root.t.dark.void : root.light ? root.c.cut : "#000000" }
        Rectangle { x: -3; y: -3; width: parent.width + 6; height: parent.height + 6; color: root.edge }
        Slab { t: root.t; c: root.c; anchors.fill: parent }
        Rectangle { width: parent.width; height: 44; color: root.old ? "transparent" : root.edge }
        Rip { t: root.t; dark: root.light; x: -3; y: -9; width: parent.width - 34; from: 1500; row: 6 }
        // Something serious stands on the wound.
        Rectangle { visible: root.note.critical; y: parent.height - 8; width: parent.width; height: 8; color: root.t.dark.hot }

        readonly property color head: root.note.critical ? "#000000" : root.old ? root.c.onTape : root.c.onPlate
        Row {
            x: 12
            height: 44
            spacing: 10
            Emblem { t: root.t; readonly property var known: Apps.known.find(k => k[0].test(root.note.app)); app: ({ emblem: known?.[1] ?? "", name: " " }); visible: !!known; on: root.old ? root.light : root.note.critical || !root.light; anchors.verticalCenter: parent.verticalCenter }
            Dot { t: root.t; height: 44; width: Math.min(implicitWidth, 400); text: root.note.app || "somebody"; color: card.head; font.pixelSize: 32 }
        }
        Dot { t: root.t; anchors { right: parent.right; rightMargin: 14 } height: 44; text: (root.note.critical ? "now · serious" : root.dated ? Qt.formatTime(root.note.at, "hh:mm") : "now"); color: root.note.critical ? "#000000" : root.old ? root.c.grey : root.c.onPlateSub; font.pixelSize: 22 }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            drag { target: card; axis: Drag.XAxis; minimumX: 3; filterChildren: true }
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
                x: 14; y: 54
                width: card.width - 28
                Dot {
                    id: title
                    t: root.t
                    width: parent.width - 100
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
        Row {
            anchors { right: parent.right; rightMargin: 14; top: parent.top; topMargin: 54 }
            spacing: 16
            Repeater {
                model: [root.longer ? root.open ? "less" : "more" : "", "×"]
                Dot {
                    id: button
                    required property string modelData
                    t: root.t
                    visible: modelData
                    height: 32
                    text: modelData
                    color: over.containsMouse ? root.c.onTape : root.c.grey
                    font.pixelSize: 22
                    MouseArea { id: over; anchors { fill: parent; margins: -6 } hoverEnabled: true; onClicked: if (button.modelData === "×") root.note.drop(); else root.open = !root.open }
                }
            }
        }
        Row {
            visible: root.note.actions.length > 0
            x: 14
            anchors { bottom: parent.bottom; bottomMargin: root.note.critical ? 20 : 12 }
            spacing: 14
            Repeater {
                model: root.note.actions
                Key { required property var modelData; t: root.t; ink: root.c.onTape; back: root.c.tape; size: 22; button: true; text: modelData.text; onClicked: root.note.run(modelData.id) }
            }
        }
        NumberAnimation { id: back; target: card; property: "x"; to: 3; duration: 120; easing.type: Easing.OutQuad }
    }
}
