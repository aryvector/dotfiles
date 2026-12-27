import QtQuick
import qs.core
import qs.services
import "kit.js" as Kit

// The song on a slab of lacquer. The red cord is its time line, the tassel hangs where it is.
Item {
    id: root
    required property var s
    width: 422; height: 286
    Draw {
        anchors.fill: parent
        pad: 10
        on: root.s
        draw: c => {
            const s = root.s, w = 410, h = 286;
            Kit.slab(c, [[26, 0], [w + 12, 8], [w - 14, h], [0, h - 10]], { fill: s.s1, line: s.hair, tone: () => {
                Kit.poly(c, [[w * .62, -5], [w + 20, -5], [w + 20, h + 5], [w * .42, h + 5]], s.s2);
                Kit.poly(c, [[w * .86, -5], [w + 20, -5], [w + 20, h + 5], [w * .74, h + 5]], s.s3);
                Kit.poly(c, [[0, -4], [w + 20, 0], [w + 20, 12], [0, 8]], s.s4);
            } });
        }
    }
    MouseArea { anchors.fill: parent; onClicked: Busy.toggle("dashboard") }
    Sleeve { x: 36; y: 30; width: 104; height: 104; s: root.s }
    Big { s: root.s; x: 162; base: 62; width: 226; font { pixelSize: 29; letterSpacing: 0.6 } fontSizeMode: Text.HorizontalFit; minimumPixelSize: 20; text: Media.player ? Media.title : "silence" }
    Mono { s: root.s; x: 161; base: 90; width: 226; color: root.s.sub; font.pixelSize: 17; text: Media.player ? Media.artist : "play a song to" }
    Mono { s: root.s; x: 159; base: 114; width: 226; color: Media.player ? root.s.muted : root.s.sub; font.pixelSize: Media.player ? 14 : 17; text: Media.player ? Media.album : "see it here" }
    Tones { x: 40; y: 138; width: 340; s: root.s }
    Rope { id: rope; x: 30; y: 202; width: 354; s: root.s; tassel: tail.visible }
    Image { id: tail; x: 30 + 354 * rope.value - 23; y: 200; width: 46; height: 102; visible: status === Image.Ready && !!Media.player; source: Themes.pictures + "samurai/pieces/tassel.png"; mipmap: true }
    // The time makes room for the tassel: beside it, on both sides of it, before it.
    component Time: Mono { visible: !!Media.player; s: root.s; elide: Text.ElideNone; base: 256; color: root.s.sub; font.pixelSize: 15 }
    readonly property var time: Media.time.replace(/^paused\s+/, "").replace(/\b0(\d:)/g, "$1").split(" / ")
    readonly property bool split: tail.visible && rope.value > 0.61 && rope.value < 0.85
    Time { end: root.split || tail.visible && rope.value >= 0.85 ? tail.x - 4 : 382; text: root.split ? root.time[0] : root.time.join(" / ") }
    Time { x: tail.x + 48; text: root.split ? root.time[1] ?? "" : "" }
    component Press: MouseArea {
        id: press
        property string sign
        width: 44; height: 42; y: 228
        hoverEnabled: true
        opacity: enabled ? 1 : 0.35
        Sign { anchors.centerIn: parent; name: press.sign; ink: press.containsMouse ? root.s.accText : root.s.fg }
    }
    Press { x: 24; sign: "prev"; enabled: Media.canPrevious; onClicked: Media.previous() }
    Lean {
        x: 72; y: 228; width: 64; height: 42; by: 10
        fill: root.s.acc
        opacity: Media.player ? 1 : 0.35
        Sign { anchors.centerIn: parent; width: 20; height: 20; name: Media.playing ? "pause" : "play" }
        MouseArea { anchors.fill: parent; onClicked: Media.toggle() }
    }
    Press { x: 142; sign: "next"; enabled: Media.canNext; onClicked: Media.next() }
}
