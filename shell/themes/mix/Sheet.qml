import QtQuick
import Quickshell
import qs.services

// The tear-off calendar: the day, the sky and the part of the day.
Item {
    id: root
    required property var t
    required property var c
    readonly property Her her: Her {}
    readonly property int code: her.code
    signal clicked
    width: 632; height: 340
    Art { name: "sheet" }
    Hand { y: 30; width: 608; height: 46; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: Qt.locale("en").toString(root.her.clock.date, "MMMM"); color: root.c.onAcc }
    Hand { x: 30; y: 54; size: 82; text: root.her.clock.date.getDate(); color: root.c.fg }
    Hand { id: name; x: 34; y: 226; size: 24; visible: implicitWidth < 250; text: Qt.locale("en").toString(root.her.clock.date, "dddd"); color: root.c.fg }
    Hand { x: 34; y: 232; visible: !name.visible; text: name.text; color: root.c.fg }
    Mono { t: root.t; x: 36; y: 282; text: "day " + Math.round((new Date(root.her.clock.date).setHours(12) - new Date(root.her.clock.date.getFullYear(), 0, 0, 12)) / 86400000); color: root.c.muted }
    Art { name: Sun.up ? "sun-sky" : "sky"; x: 264; y: 84 }
    // Clouds and what falls from them stand before it.
    Sign { visible: root.her.sky > 0; x: 368; y: 196; size: 4; name: ["cloud", "cloud", "fog", "rain", "snow", "storm"][Math.max(0, root.her.sky)]; ink: root.c.fg; Rectangle { z: -1; anchors { fill: parent; margins: -6 } color: root.c.bg } }
    Mono { t: root.t; x: 150; y: 282; width: 396; horizontalAlignment: Text.AlignRight; text: root.her.code < 0 ? "" : `${Weather.name(root.her.code)}, ${Math.round(Weather.now.current.temperature_2m)}°`; color: root.c.fg }
    Repeater {
        model: root.her.parts
        Rectangle {
            required property string modelData
            required property int index
            readonly property bool on: index === root.her.part
            x: 450; y: 92 + 34 * index
            width: 150; height: 30
            color: on ? root.c.acc : "transparent"
            Mono { t: root.t; x: 12; anchors.verticalCenter: parent.verticalCenter; text: parent.modelData; color: parent.on ? root.c.onAcc : root.c.muted }
        }
    }
    MouseArea { x: 8; y: 28; width: 600; height: 290; onClicked: root.clicked() }
}
