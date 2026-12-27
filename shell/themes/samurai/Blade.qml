import QtQuick
import qs.services
import "kit.js" as Kit
import "sword.js" as Sword

// The volume as the sword, straight and quiet: what is out of the scabbard is the level, and the mouth of the scabbard is what you
// pull. Above 100 it burns; muted it is tied shut.
Item {
    id: root
    required property var s
    readonly property real k: 0.52
    readonly property real length: (width - 112) / k - 20       // what shows 100, in the units of the sword
    readonly property int volume: Audio.volume
    readonly property bool off: Audio.muted
    implicitHeight: 80
    clip: true
    Draw {
        width: parent.width; height: 100
        on: [root.s, root.volume, root.off, root.width]
        draw: (c, w) => {
            const L = root.length, A = Sword.arc(90 / root.k, 60, -L / 2 / 9000 * 57.2958, 9000);
            c.translate(0, 12); c.scale(root.k, root.k);
            Kit.line(c, [[90 / root.k + 4, 100], [w / root.k, 100]], root.s.hair, 3);
            if (root.volume > 100 && !root.off) Sword.fire(c, A, L, root.volume, .6);
            Sword.sword(c, A, L, root.volume, root.off);
        }
    }
    MouseArea {
        anchors.fill: parent
        function go(x) { if (Audio.speaker?.audio) Audio.speaker.audio.volume = Math.round(100 * Math.max(0, Math.min(1, (x - 90 - 8) / (root.length * root.k)))) / 100 }
        onPressed: event => go(event.x)
        onPositionChanged: event => go(event.x)
        onWheel: event => Audio.wheel(event)
    }
}
