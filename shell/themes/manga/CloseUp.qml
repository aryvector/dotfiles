import QtQuick
import qs.services
import "gfx.js" as Gfx

// The chosen window once more, whole and large, with the lines of a close-up behind it. It draws the picture that the
// small panel already takes, so it costs no second one.
Item {
    id: root
    required property var s
    required property real unit
    property Item thumb: null
    property string place          // the page it is on
    readonly property bool pictured: thumb?.view.hasContent ?? false
    readonly property bool roomy: width > 1000
    readonly property real shape: thumb?.shape ?? 1
    readonly property real tall: Math.min(height - 72, (roomy ? width * 0.62 : width - 80) / shape)

    clip: true
    Rectangle { anchors.fill: parent; color: root.s.card }
    Lines { anchors.fill: parent; path: Gfx.focus; box: Qt.size(1000, 400); ink: root.s.fg; opacity: 0.85 }
    Rectangle { x: picture.x + 12; y: picture.y + 12; width: picture.width + 4; height: picture.height + 4; color: root.s.acc }
    Rectangle { anchors { fill: picture; margins: -4 } color: root.s.fg }
    Rectangle { anchors.fill: picture; color: root.s.card }
    ShaderEffectSource {
        id: picture
        sourceItem: root.pictured ? root.thumb.view : null
        x: root.roomy ? 60 : (parent.width - width) / 2
        y: (parent.height - height) / 2 + 8
        width: root.shape * root.tall
        height: root.tall
        textureSize: Qt.size(Math.round(width * root.unit), Math.round(height * root.unit))
    }
    Sticker { visible: !root.pictured && !!root.thumb; anchors.centerIn: picture; s: root.s; w: root.thumb?.w ?? null; width: 0.7 * Math.min(picture.width, picture.height); height: width }
    Rectangle {
        visible: root.roomy && !!root.thumb
        x: picture.x + picture.width + 60
        anchors.verticalCenter: parent.verticalCenter
        width: root.width - x - 50; height: words.height + 56
        color: root.s.bg
        border { width: 4; color: root.s.fg }
        Column {
            id: words
            x: 28; y: 28
            width: parent.width - 56
            spacing: 12
            Dela { width: parent.width; elide: Text.ElideRight; s: root.s; font.pixelSize: 46; text: root.thumb?.app.name ?? "" }
            Serif { width: parent.width; s: root.s; font.pixelSize: 24; wrapMode: Text.Wrap; maximumLineCount: 3; visible: text.toLowerCase() !== root.thumb?.app.name.toLowerCase(); text: root.thumb?.w?.title ?? "" }
            Mono { width: parent.width; s: root.s; color: root.s.muted; font.pixelSize: 16; text: "page " + root.place + (root.thumb?.floating ? " · floating" : "") }
        }
    }
    Tag { s: root.s; spot: true; text: "close-up" }
    Rectangle { anchors.fill: parent; color: "transparent"; border { width: 3; color: root.s.fg } }
}
