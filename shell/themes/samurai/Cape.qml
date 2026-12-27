import QtQuick
import Quickshell
import qs.core
import qs.services
import "kit.js" as Kit

// The weather on a piece cut out of her cape: seam, zip and press stud. Without a town it is the week, and a click asks for one.
Item {
    id: root
    required property var s
    property int week: 0
    readonly property var now: Weather.now?.current ?? null
    readonly property bool night: { const day = Weather.now?.daily; return !!day && (clock.date < new Date(day.sunrise[0]) || clock.date > new Date(day.sunset[0])) }
    readonly property var hours: Weather.hours.slice(0, 4)
    width: 372; height: 318
    SystemClock { id: clock; precision: SystemClock.Minutes }
    Draw {
        anchors.fill: parent
        pad: 14
        on: [root.s, root.now ? Math.round(root.now.temperature_2m) : "", root.week, root.hours.length]
        draw: c => {
            const C = Kit.C, p = [[0, 16], [344, 0], [372, 40], [356, 318], [16, 306]];
            Kit.poly(c, p, C.black, C.black, 10);
            for (let i = 0; i < 13; i++) {
                const x = 372 - 16 * i / 12.6 - 6, y = 48 + 264 * i / 12.6;
                Kit.poly(c, [[x - 2, y], [x + 13, y - 1], [x + 12, y + 12], [x - 3, y + 13]], C.black);
                Kit.poly(c, [[x, y + 2], [x + 10 + i % 2 * 2, y + 1], [x + 9 + i % 2 * 2, y + 9], [x - 1, y + 10]], "#c9c5cd");
            }
            Kit.within(c, p, () => {
                Kit.poly(c, p, C.teal);
                Kit.path(c, "M230 -10Q250 130 140 330H400V-10Z", C.teal2);
                Kit.path(c, "M300 -10Q330 120 262 330H400V-10Z", "#1f434c");
                Kit.path(c, "M-6 16L60 8Q30 150 44 330H-6Z", "#467a83");
                Kit.faint(c, .7, () => Kit.path(c, "M120 4Q98 90 112 200L134 2Z", "#467a83"));
            });
            Kit.line(c, [[14, 30], [336, 15], [352, 40]], "#12262b", 2.4);
            Kit.dashes(c, 16, 38, 334, 23, "#0f2025", 2.4);
            Kit.dashes(c, 22, 204, 346, 196, "#0f2025", 2.4);
            Kit.rivet(c, 338, 296, 7);
            const big = root.now ? Math.round(root.now.temperature_2m) + "°" : String(root.week), wide = Kit.glyphs(big, 0, 0, 112).w;
            Kit.number(c, big, 32, 62, 112, C.white, Math.min(1, 128 / wide));
        }
    }
    component Word: Mono { s: root.s; color: "#fdfcf8" }
    Sign { visible: !!root.now; x: 176; y: 66; width: 54; height: 54; name: Kit.sky(root.now?.weather_code ?? 0, root.night) }
    Big { visible: !root.now; s: root.s; x: 176; base: 112; color: "#fdfcf8"; font.pixelSize: 40; text: "week" }
    Word { x: 176; base: 146; width: 178; font { pixelSize: 21; bold: true } text: root.now ? Weather.name(root.now.weather_code) : Weather.place ? "no answer" : "no weather" }
    Word { x: 176; base: 172; width: 170; font.underline: !Weather.place; text: Weather.town || "set a town" }
    Repeater {
        model: root.hours.length
        Item {
            id: hour
            required property int index
            readonly property var one: root.hours[index] ?? root.hours[0]
            x: 58 + index * 78; y: -index * 1.6
            Word { mid: 0.01; base: 232; font.pixelSize: 15; text: hour.one?.at ?? "" }
            Sign { x: -12; y: 242; name: Kit.sky(hour.one?.code ?? 0, root.night) }
            Word { mid: 2; base: 290; font { pixelSize: 17; bold: true } text: hour.one?.warm ?? "" }
        }
    }
    Word { visible: !root.hours.length; x: 34; base: 250; width: 300; text: Settings.date(clock.date, "dddd d MMMM").toLowerCase() }
    MouseArea { anchors.fill: parent; onClicked: if (Weather.place) Busy.toggle("dashboard"); else Settings.show("weather") }
}
