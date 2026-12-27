import QtQuick
import Quickshell
import qs.core
import qs.services
import "kit.js" as Kit
import "skin.js" as Skin

// The time in slabs, white hot where the minutes stand, so once an hour from left to right. The sword cuts it.
Item {
    id: root
    required property var t
    readonly property var s: Skin.of(t, Look.light)
    readonly property bool foreign: { const name = Look.picture("samurai").split("/").pop(); return name !== t.picture && t.pictures?.[name]?.at === undefined }      // on any other picture the slabs get an ink edge
    implicitWidth: 1515
    implicitHeight: 830
    transformOrigin: Item.TopLeft
    Draw {
        id: slabs
        readonly property string hour: Settings.hour(clock.date)
        readonly property string half: Settings.half(clock.date)
        anchors.fill: parent
        pad: 30
        on: [root.s, hour, clock.date.getMinutes(), half, root.foreign]
        draw: (c, w, h) => {
            const minutes = clock.date.getMinutes(), text = hour + String(minutes).padStart(2, "0");
            Kit.start(11);
            Kit.time(c, text, {
                x: 0, y: 0, h, gap: 15, edge: root.foreign ? Kit.C.black : "", sx: text.length === 4 ? 0.8 : 1.117, cut: [922, 454, 22.5], shift: 22, heat: minutes / 60,
                cols: root.s.light ? Kit.DAY : Kit.TIME, bg: root.s.bg, cracks: [[-4, 554, 170, .12, 20], [406, 834, 150, -1.2, 22], [1016, -6, 140, 1.2, 18]],
                over: c => {
                    Kit.faint(c, .6, () => { Kit.blade(c, -104, 874, 456, 354, 120, 40, "#dd3c22"); Kit.blade(c, -4, 214, 356, 44, 50, 20, "#e3432a") });
                    Kit.faint(c, .55, () => { Kit.blade(c, 236, -26, 696, 694, 70, -60, "#dd3c22"); Kit.blade(c, 1636, 894, 1356, 274, 80, -30, "#dd3c22") });
                }
            });
            if (half) Kit.slab(c, [[16, h - 104], [142, h - 104], [122, h - 14], [-4, h - 14]], { fill: root.s.plate, line: root.s.hair });
        }
    }
    Big { visible: slabs.half; s: root.s; mid: 68; base: 830 - 40; font.pixelSize: 50; text: slabs.half }
    SystemClock { id: clock; precision: SystemClock.Minutes }
}
