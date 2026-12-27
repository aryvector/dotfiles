import QtQuick
import qs.services

// What plays: its cover, its name, how far it is as a bar code, and the three signs.
Item {
    id: root
    required property var t
    required property var c
    height: 128
    component Knob: MouseArea {
        property alias name: sign.name
        property alias size: sign.size
        width: 46; height: 52
        opacity: enabled ? 1 : 0.4
        hoverEnabled: true
        Rectangle { visible: parent.containsMouse; anchors.fill: parent; color: root.c.ghost }
        Sign { id: sign; anchors.centerIn: parent; size: 32; weight: 2.8; color: root.c.fg }
    }
    Rectangle {
        width: 128; height: 128; color: root.c.ghost
        Slap { visible: !cover.visible; t: root.t; name: "music"; anchors.centerIn: parent; width: 96 }
        Image { id: cover; visible: status === Image.Ready; anchors.fill: parent; source: Media.cover; sourceSize.width: 260; fillMode: Image.PreserveAspectCrop; asynchronous: true; cache: false }
    }
    Big { t: root.t; x: 148; y: 6; width: knobs.x - x - 14; text: Media.title.toLowerCase() || "nothing plays"; color: root.c.fg; font.pixelSize: 26 }
    Txt { t: root.t; x: 148; y: 48; width: knobs.x - x - 14; text: Media.artist.toLowerCase() || "unknown"; color: root.c.muted }
    Code { x: 148; y: 90; width: knobs.x - x - 14; height: 22; seed: 5; part: root.part(Media.time); ink: root.c.acc; rest: root.c.rest }
    function part(time) { const [now, all] = time.split(" / ").map(text => text.split(":").reduce((sum, n) => 60 * sum + +n, 0)); return all > 0 ? Math.min(1, now / all) : 0 }
    Row {
        id: knobs
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        Knob { name: "prev"; enabled: Media.canPrevious; onClicked: Media.previous() }
        Knob { width: 54; size: 40; name: Media.playing ? "pause" : "play"; onClicked: Media.toggle() }
        Knob { name: "next"; enabled: Media.canNext; onClicked: Media.next() }
    }
}
