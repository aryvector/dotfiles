import QtQuick
import Quickshell
import qs.core

// The title of the page: old-style numerals, 400 units high.
Item {
    id: root
    required property var t
    implicitWidth: numerals.implicitWidth
    implicitHeight: 400
    transformOrigin: Item.TopLeft
    Serif {
        id: numerals
        t: root.t
        elide: Text.ElideNone
        renderTypeQuality: Text.VeryHighRenderTypeQuality
        text: Qt.formatTime(clock.date, "hh:mm")
        color: Look.light ? root.t.light.fg : root.t.dark.fg
        font { pixelSize: 400; letterSpacing: -10 }
    }
    SystemClock { id: clock; precision: SystemClock.Minutes }
}
