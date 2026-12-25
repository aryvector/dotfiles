import QtQuick
import QtQuick.Shapes
import qs.services

// Back, play or pause, on.
Row {
    id: root
    required property var t
    property real size: 70
    spacing: 14
    component Key: Item {
        id: key
        property bool can: true
        property bool strong: false
        property string shape
        signal clicked
        width: root.size * (strong ? 1.7 : 1.2); height: root.size
        opacity: can ? 1 : 0.35
        Rectangle { anchors.fill: parent; antialiasing: true; color: key.strong ? root.t.now.acc : over.containsMouse ? root.t.now.fg : root.t.now.bg; border { width: key.strong && !over.containsMouse ? 0 : 4; color: root.t.now.fg } }
        Shape {
            anchors.centerIn: parent
            width: 100; height: 100
            scale: root.size / 190
            preferredRendererType: Shape.CurveRenderer
            ShapePath { strokeWidth: -1; fillColor: key.strong ? root.t.now.black : over.containsMouse ? root.t.now.bg : root.t.now.fg; PathSvg { path: key.shape } }
        }
        MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; enabled: key.can; onClicked: key.clicked() }
    }
    Key { can: Media.player?.canGoPrevious ?? false; shape: "M96 6 L96 94 L30 50 Z M8 6 H26 V94 H8 Z"; onClicked: Media.player.previous() }
    Key { strong: true; can: Media.player?.canTogglePlaying ?? false; shape: Media.playing ? "M14 4 H42 V96 H14 Z M58 4 H86 V96 H58 Z" : "M16 2 L96 50 L16 98 Z"; onClicked: Media.player.togglePlaying() }
    Key { can: Media.player?.canGoNext ?? false; shape: "M4 6 L4 94 L70 50 Z M74 6 H92 V94 H74 Z"; onClicked: Media.player.next() }
}
