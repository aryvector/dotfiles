import QtQuick
import Quickshell
import qs.services

// The end of the running head: the date, the sign of config and the time. The balloons measure it too, to find the bell beside it.
Row {
    id: root
    required property var s
    property bool button: false
    property var tip: null          // the word under the pointer, in the bar
    spacing: 4
    Mono { height: time.height; verticalAlignment: Text.AlignVCenter; s: root.s; color: root.s.muted; font.bold: true; text: Settings.date(clock.date, "ddd d MMM").toLowerCase()
        MouseArea { anchors { fill: parent; margins: -16; leftMargin: -8; rightMargin: -7 } enabled: root.button; onClicked: Busy.toggle("dashboard") }
    }
    Item {
        width: 46; height: time.height
        BarMark { what: "settings"; y: (parent.height - 60) / 2; width: 46; height: 60; from: Qt.resolvedUrl("signs/"); size: 28; gap: 18; tip: root.tip; enabled: root.button }
    }
    Dela { id: time; head: true; s: root.s; font.pixelSize: 28; text: Settings.time(clock.date)
        MouseArea { anchors { fill: parent; margins: -16; leftMargin: -7; rightMargin: -40 } enabled: root.button; onClicked: Busy.toggle("dashboard") }
    }
    SystemClock { id: clock; precision: SystemClock.Minutes }
}
