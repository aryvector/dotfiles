import QtQuick
import Quickshell.Widgets
import qs.services

// What plays: its cover, its name, and the three signs.
Item {
    id: root
    required property var t
    required property var c
    property real side: height            // of the cover
    ClippingRectangle {
        width: root.side; height: root.side; radius: root.side / 4
        color: root.c.pink1
        border { width: 5; color: root.c.line }
        Sign { visible: !cover.visible; anchors.centerIn: parent; size: root.side * 0.5; name: "note"; color: root.c.fg }
        Image { id: cover; visible: status === Image.Ready; anchors.fill: parent; source: Media.cover; sourceSize.width: 260; fillMode: Image.PreserveAspectCrop; asynchronous: true; cache: false }
    }
    Big { t: root.t; x: root.side + 20; y: -2; width: root.width - x; text: Media.title.toLowerCase() || "nobody sings"; color: root.c.fg; font.pixelSize: 34 }
    Txt { t: root.t; x: root.side + 20; y: 38; width: root.width - x; text: Media.artist.toLowerCase() || "unknown"; color: root.c.muted }
    Row {
        x: root.side + 14; y: 68
        spacing: 12
        component Knob: MouseArea {
            property alias name: sign.name
            width: 44; height: 44
            opacity: enabled ? 1 : 0.4
            hoverEnabled: true
            Rectangle { visible: parent.containsMouse; anchors.fill: parent; radius: 22; color: root.c.raised }
            Sign { id: sign; anchors.centerIn: parent; size: 32; weight: 3.2; color: root.c.fg }
        }
        Knob { name: "prev"; enabled: Media.canPrevious; onClicked: Media.previous() }
        Knob { name: Media.playing ? "pause" : "play"; onClicked: Media.toggle() }
        Knob { name: "next"; enabled: Media.canNext; onClicked: Media.next() }
    }
}
