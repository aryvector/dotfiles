import QtQuick
import Quickshell
import qs.core
import qs.services
import "skin.js" as Skin

// The large numerals. They lean 8 degrees, from the foot of the letters.
Item {
    id: root
    required property var t
    readonly property var s: Skin.of(t, Look.light)
    readonly property var c: s.now
    implicitWidth: numerals.width + 37 + (half.text ? half.width + 16 : 0)
    implicitHeight: 264
    transformOrigin: Item.TopLeft
    Slant {
        lean: 0.1405
        x: lean * height / 2
        width: numerals.width; height: 264
        Display {
            id: numerals
            t: root.s
            textFormat: Text.StyledText; renderTypeQuality: Text.VeryHighRenderTypeQuality
            text: (Settings.hour(clock.date) + Qt.formatTime(clock.date, ":mm")).replace(":", `<font color="${root.c.accText}">:</font>`)
            color: root.c.fg
            font { pixelSize: 264; letterSpacing: -2.64 }
        }
        Display { id: half; t: root.t; anchors { left: numerals.right; leftMargin: 16; bottom: parent.bottom; bottomMargin: 24 } text: Settings.half(clock.date); color: root.c.accText; font.pixelSize: 72 }
    }
    SystemClock { id: clock; precision: SystemClock.Minutes }
}
