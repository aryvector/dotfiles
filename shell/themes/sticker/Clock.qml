import QtQuick
import Quickshell
import qs.core
import qs.services

// The time in large numerals with a hard shadow.
Tag {
    id: root
    ink: Look.light ? t.light.fg : t.dark.fg
    transformOrigin: Item.TopLeft
    text: Settings.time(clock.date).split(" ")[0]
    // "pm" small, over the end of the numerals.
    Mono { t: root.t; visible: text; x: root.width + 12; y: 0.14 * root.size; text: Settings.half(clock.date); color: root.t.dark.pink; font { pixelSize: 0.2 * root.size; bold: true } }
    SystemClock { id: clock; precision: SystemClock.Minutes }
}
