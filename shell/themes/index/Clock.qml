import QtQuick
import Quickshell
import qs.core
import "skin.js" as Skin

// The time as a headline: the old style numerals of a book, as large as they get.
Item {
    id: root
    required property var t
    readonly property var s: Skin.of(t, Look.light)
    implicitWidth: Math.ceil(numerals.implicitWidth) - 28      // they are not all as wide
    implicitHeight: 272
    transformOrigin: Item.TopLeft
    // Its sides and the room over the numerals are left out.
    Text {
        id: numerals
        x: -14
        height: parent.height
        verticalAlignment: Text.AlignVCenter
        color: root.s.fg
        font { family: root.s.serif; pixelSize: 316; letterSpacing: -6.3 }
        renderType: Text.CurveRendering
        text: Qt.formatTime(clock.date, "HH:mm")
    }
    SystemClock { id: clock; precision: SystemClock.Minutes }
}
