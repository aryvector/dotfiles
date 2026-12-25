import QtQuick
import Quickshell
import qs.services

// The end of the running head: the date, the sign of config and the time. The balloons measure it too, to find the bell beside it.
Row {
    id: root
    required property var s
    property bool button: false
    spacing: 14
    Mono { height: time.height; verticalAlignment: Text.AlignVCenter; s: root.s; color: root.s.muted; font.bold: true; text: Settings.date(clock.date, "ddd d MMM").toLowerCase()
        MouseArea { anchors { fill: parent; margins: -16; leftMargin: -8; rightMargin: -7 } enabled: root.button; onClicked: Busy.toggle("dashboard") }
    }
    Sticker {
        anchors.verticalCenter: parent.verticalCenter
        s: root.s
        app: ({ emblem: "settings", name: "config" })
        on: Busy.sheet === "config"
        MouseArea { anchors { fill: parent; topMargin: -16; bottomMargin: -14; leftMargin: -7; rightMargin: -7 } enabled: root.button; onClicked: Busy.toggle("config") }
    }
    Dela { id: time; s: root.s; font.pixelSize: 28; text: Settings.time(clock.date)
        MouseArea { anchors { fill: parent; margins: -16; leftMargin: -7; rightMargin: -40 } enabled: root.button; onClicked: Busy.toggle("dashboard") }
    }
    SystemClock { id: clock; precision: SystemClock.Minutes }
}
