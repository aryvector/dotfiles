import QtQuick
import Quickshell
import qs.core

// The large numerals. They lean 8 degrees, from the foot of the letters.
Item {
    id: root
    required property var t
    readonly property var c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark
    implicitWidth: numerals.width + 37
    implicitHeight: 264
    transformOrigin: Item.TopLeft
    Slant {
        lean: 0.1405
        x: lean * height / 2
        width: numerals.width; height: 264
        Display {
            id: numerals
            t: root.t
            textFormat: Text.StyledText; renderTypeQuality: Text.VeryHighRenderTypeQuality
            text: Qt.formatTime(clock.date, "hh:mm").replace(":", `<font color="${root.c.accText}">:</font>`)
            color: root.c.fg
            font { pixelSize: 264; letterSpacing: -2.64 }
        }
    }
    SystemClock { id: clock; precision: SystemClock.Minutes }
}
