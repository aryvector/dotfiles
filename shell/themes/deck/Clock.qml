import QtQuick
import Quickshell
import qs.core
import qs.services

// The readout of the time. The seconds stand still where no desktop can be seen.
Item {
    id: root
    required property var t
    readonly property var k: Object.assign({}, t, { c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark })
    implicitWidth: hours.width + seconds.width + 6
    implicitHeight: 118
    transformOrigin: Item.TopLeft
    Mono {
        id: hours
        k: root.k
        x: -7; y: -28
        text: Settings.time(clock.date).split(" ")[0]
        font { pixelSize: 132; bold: true; letterSpacing: -2.64 }
    }
    Mono {
        id: seconds
        k: root.k
        anchors { left: hours.right; baseline: hours.baseline }
        text: (Qt.formatTime(clock.date, ":ss") + " " + Settings.half(clock.date)).trim()
        color: root.k.c.muted
        font { pixelSize: 44; bold: true }
    }
    SystemClock { id: clock; precision: Windows.bare.length ? SystemClock.Seconds : SystemClock.Minutes }
}
