import QtQuick
import QtQuick.Effects
import Quickshell.Hyprland
import qs.core
import qs.services

// What a tiled window wears: it lies on a label of cream paper, with its name and a bar code on the strip above it and the sticker
// of its program on the corner. Drawn below every window at the size Hyprland's gaps leave, so nothing of it lies on what the window shows.
Item {
    id: root
    required property var t
    required property var c
    property var w: null
    property bool on: false
    readonly property var app: Apps.of(w)
    readonly property string called: app.name.toLowerCase()
    // Without the name of the program at its end: that one stands beside it.
    readonly property string says: { const words = w ? Apps.title(w) : "", at = words.toLowerCase().lastIndexOf(called.split(" ")[0]), rest = /^(.*\S)\s+[-–—]\s+$/.exec(words.slice(0, Math.max(0, at)))?.[1]; return rest && !/[-–—] .*[-–—] /.test(words.slice(at)) ? rest : words }
    readonly property bool small: width < 760

    RectangularShadow { anchors.fill: parent; offset.y: 5; blur: 14; color: "#6614183a" }
    Rectangle { anchors.fill: parent; color: root.c.paper }
    Rectangle { x: 6; y: 6; width: parent.width - 12; height: Math.min(40, parent.height - 12); color: root.on ? root.c.head : root.c.idle }
    MouseArea {
        width: parent.width; height: 46
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        onClicked: event => event.button === Qt.MiddleButton ? Windows.close(root.w) : Windows.go(root.w)
    }
    Row {
        x: 76; y: 6; height: 40
        spacing: 14
        Big {
            id: title
            t: root.t
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, ends.x - 76 - (name.visible ? name.width + 14 : 0) - 24)
            text: root.says || root.called
            color: root.c.ink
            font.pixelSize: 19
        }
        Txt { id: name; t: root.t; visible: !!root.says && root.says.toLowerCase() !== root.called && !root.small; width: Math.min(implicitWidth, 220); anchors.verticalCenter: parent.verticalCenter; text: root.called; color: root.c.ink; font.pixelSize: 16 }
    }
    Row {
        id: ends
        anchors { right: parent.right; rightMargin: 14 }
        y: 12
        spacing: 6
        Code { visible: !root.small; thin: true; width: 150; height: 28; opacity: root.on ? 1 : 0.4; ink: root.c.ink; seed: 77 }
        Repeater {
            model: [["float", "float"], ["max", "max"], ["x", "close"]]
            Rectangle {
                id: key
                required property var modelData
                readonly property bool last: modelData[1] === "close"
                width: 28; height: 28
                color: !root.on ? root.c.lost : last ? root.c.orange : root.c.ink
                Rectangle { anchors.fill: parent; visible: at.containsMouse; color: sign.color; opacity: 0.25 }
                Sign { id: sign; anchors.centerIn: parent; size: 17; weight: 3.2; name: key.modelData[0]; color: root.on && !key.last ? root.c.paper : root.c.ink }
                MouseArea {
                    id: at
                    anchors { fill: parent; margins: -3 }
                    hoverEnabled: true
                    onClicked: {
                        const to = `"address:0x${root.w.address}"`;
                        if (key.last) Windows.close(root.w);
                        else Hyprland.dispatch(key.modelData[1] === "float" ? `hl.dsp.window.float({ action = "enable", window = ${to} })` : `hl.dsp.window.fullscreen({ mode = "maximized", window = ${to} })`);
                    }
                }
            }
        }
    }
    Emblem { t: root.t; w: root.w; x: 2; y: -12; width: 66; rotation: -7 }
}
