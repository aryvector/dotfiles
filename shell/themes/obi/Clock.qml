import QtQuick
import Quickshell
import qs.core
import qs.services

// The title of the page: old-style numerals, 400 units high.
Item {
    id: root
    required property var t
    implicitWidth: numerals.implicitWidth + (half.text ? 20 + half.implicitWidth : 0)
    implicitHeight: 400
    transformOrigin: Item.TopLeft
    Serif {
        id: numerals
        t: root.t
        elide: Text.ElideNone
        renderTypeQuality: Text.VeryHighRenderTypeQuality
        text: Settings.hour(clock.date) + ":" + Qt.formatTime(clock.date, "mm")
        color: Look.light ? root.t.light.fg : root.t.dark.fg
        font { pixelSize: 400; letterSpacing: -10 }
    }
    Serif { id: half; t: root.t; x: numerals.implicitWidth + 20; y: 90; text: Settings.half(clock.date); color: numerals.color; font { pixelSize: 84; italic: true } }
    SystemClock { id: clock; precision: SystemClock.Minutes }
}
