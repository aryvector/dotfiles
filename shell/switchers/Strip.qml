import QtQuick
import qs.core

// What the chosen theme wears: its wallpapers, its cursors, dark or light. The same in every face, in the colours of that face.
Row {
    id: root
    property real tile: 112             // how high a picture is
    property real reach: 1800           // how wide all of it may be
    property real radius: 0
    property real size: 15
    property string family: "JetBrains Mono"
    property color ink: "#e8e6df"
    property color sub: "#8a8a8a"
    property color accent: "#c6ff00"
    property color field: "#151515"     // behind a picture that is not there yet, and a button that is off
    property color blank: "#0e0e0e"
    readonly property real wide: Math.round(tile * 16 / 9)
    readonly property int count: Switch.walls
    readonly property int fits: Math.min(count, Math.max(1, Math.floor((reach - Switch.cursors.length * (tile * 0.8 + 12) - look.width - 60) / (wide + 12))))
    readonly property int first: Math.max(0, Math.min(Switch.hanging - 2, count - fits))
    visible: Switch.built
    spacing: 30

    component Label: Text { color: root.sub; textFormat: Text.PlainText; font { family: root.family; pixelSize: root.size } }
    component Tile: Rectangle {
        id: tile
        property bool on
        signal picked
        height: root.tile
        radius: root.radius
        color: root.field
        opacity: on || over.hovered ? 1 : 0.78
        Rectangle { anchors { fill: parent; margins: -4 } z: 1; visible: tile.on; radius: root.radius ? root.radius + 4 : 0; color: "transparent"; border { width: 4; color: root.accent } }
        HoverHandler { id: over }
        TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: tile.picked(); onDoubleTapped: Switch.apply(false) }      // the click is its own, not also that of a card behind it
    }

    Column {
        spacing: 9
        Row {
            spacing: 12
            Repeater {
                model: root.fits
                Tile {
                    id: wall
                    required property int index
                    readonly property int i: index + root.first
                    readonly property var p: Switch.pictures[i] ?? null
                    width: root.wide
                    on: i === Switch.hanging
                    onPicked: Switch.hang(i)
                    Image {
                        anchors.fill: parent
                        // For a moment the list is still that of the theme before.
                        source: wall.p?.file && wall.p.url.startsWith(Themes.pictures + Switch.t.id + "/") ? Switch.view(Switch.t.id, wall.p.file).url : ""
                        sourceSize.height: 2 * root.tile
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true; retainWhileLoading: true
                    }
                }
            }
            WheelHandler {
                property real turned: 0
                onWheel: event => { turned += event.angleDelta.y; if (Math.abs(turned) >= 120) { Switch.wall(turned < 0 ? 1 : -1); turned = 0 } }
            }
        }
        Label { text: Switch.pictures[Switch.hanging]?.file ? `wallpaper ${Switch.hanging + 1} of ${root.count}` + (Switch.draft.rotate ? ", a new one every 30 min" : "") : "no wallpaper" }
    }
    Column {
        spacing: 9
        Row {
            spacing: 12
            Repeater {
                model: Switch.cursors
                Tile {
                    required property string modelData
                    required property int index
                    width: root.tile * 0.8
                    on: index === Switch.cursor
                    onPicked: Switch.point(index)
                    // The first of the four shapes in the picture is the arrow.
                    Image { anchors.centerIn: parent; width: parent.height * 0.74; height: width; source: Switch.t.id ? Themes.folder + Switch.t.id + "/preview/cursor" + (parent.modelData ? "-" + parent.modelData : "") + ".png" : ""; sourceClipRect: Qt.rect(0, 0, 64, 64); mipmap: true }
                }
            }
        }
        Label { text: Switch.cursor < 0 ? `cursor from ${Switch.giver("cursor")?.name ?? "the main menu"}` : `cursor ${Switch.cursor + 1} of ${Switch.cursors.length}` }
    }
    Column {
        id: look
        width: Math.max(96, root.tile * 1.35)
        spacing: 8
        Repeater {
            model: ["dark", "light"]
            Rectangle {
                id: choice
                required property string modelData
                required property int index
                readonly property bool on: Switch.draft.look === modelData
                width: look.width; height: (root.tile - 8) / 2
                radius: root.radius
                color: on ? root.ink : root.field
                Text { anchors.centerIn: parent; text: choice.modelData; color: choice.on ? root.blank : root.ink; font { family: root.family; pixelSize: Math.round(root.tile * 0.2); weight: Font.Medium } }
                TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: Switch.setLight(choice.index) }
            }
        }
        Label { text: Switch.draft.sun ? "by the sun" : "" }
    }
}
