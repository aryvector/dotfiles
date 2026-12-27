import QtQuick
import qs.core
import qs.services

// What a tiled window wears: a line around it and a collar above it. In use it is the sailor collar with the bow. Drawn below
// every window at the size Hyprland's gaps leave, so nothing of it lies on what the window shows.
Item {
    id: root
    required property var t
    required property var c
    property var w: null
    property bool on: false
    property real screenWidth: 0
    readonly property string app: w ? Apps.of(w).name.toLowerCase() : ""
    // Without the name of the program at its end: that one stands beside it.
    readonly property string says: { const words = w ? Apps.title(w) : "", at = words.toLowerCase().lastIndexOf(app.split(" ")[0]), rest = /^(.*\S)\s+[-–—]\s+$/.exec(words.slice(0, Math.max(0, at)))?.[1]; return rest && !/[-–—] .*[-–—] /.test(words.slice(at)) ? rest : words }

    Rectangle { y: 12; width: parent.width; height: parent.height; radius: 36; color: root.c.drop; opacity: 0.33 }
    Rectangle { anchors.fill: parent; radius: 36; color: root.c.line }
    Rectangle {
        x: 6; y: 6; width: parent.width - 12; height: Math.min(96, parent.height - 12)
        topLeftRadius: 30; topRightRadius: 30
        color: root.on ? root.c.navy : root.c.pale
        clip: true
        Rectangle { visible: root.on; x: 0; y: 25; width: parent.width; height: 4; color: root.c.stripe }
    }
    Row {
        x: root.on ? 84 : 28; y: 5; height: root.on ? 27 : 36
        spacing: 14
        Big {
            t: root.t
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, root.width - parent.x - small.implicitWidth - 56)
            visible: width > 40
            text: root.says || root.app
            color: root.on ? root.c.onNavy : root.c.onPale
            font.pixelSize: 20
        }
        Txt { id: small; t: root.t; visible: root.says && text !== root.says.toLowerCase(); anchors.verticalCenter: parent.verticalCenter; text: root.app; color: root.on ? root.c.onNavy : root.c.onPale; font.pixelSize: 16 }
    }
    Sewn { visible: root.on; t: root.t; light: Look.light; name: "bow-navy"; x: -8; y: -9; width: 82; height: 57 }
    MouseArea {
        width: parent.width; height: 38
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        onClicked: event => event.button === Qt.MiddleButton ? Windows.close(root.w) : Windows.go(root.w)
    }
}
