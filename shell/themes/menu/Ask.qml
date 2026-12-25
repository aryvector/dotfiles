import QtQuick
import qs.services

// The second yes: for the VPN and for the power. It stands away from the place that was clicked, so a double click does not answer.
Slant {
    id: root
    required property var t
    property bool small: false           // in a list under the bar
    readonly property var c: t.dark
    readonly property string about: Switches.ask
    // Kept while it closes.
    readonly property var words: ({
        vpn: ["vpn off?", "Your real address becomes visible at once.", "yes, turn it off"],
        suspend: ["suspend?", Switches.here.some(s => s.name === "awake" && s.on) ? "Stay awake is on: the computer will refuse." : "The screen locks first.", "yes, suspend"],
        reboot: ["reboot?", "What is not saved is lost, downloads stop.", "yes, reboot"],
        poweroff: ["power off?", "What is not saved is lost, downloads stop.", "yes, power off"]
    })[about] ?? ["", "", ""]
    visible: about !== ""
    height: 218

    Rectangle { x: -14; y: 14; width: parent.width; height: parent.height; antialiasing: true; color: root.c.deep }
    Rectangle { anchors.fill: parent; antialiasing: true; color: root.c.acc; border { width: 4; color: root.c.bg } }
    MouseArea { anchors.fill: parent }
    Display { t: root.t; x: 44; y: 28; text: root.words[0]; color: root.c.bg; font.pixelSize: root.small ? 64 : 80 }
    Mono { t: root.t; up: true; x: 44; y: 118; text: root.words[1]; color: root.c.bg; font { pixelSize: root.small ? 13 : 16; bold: true } }
    Row {
        x: 44; y: 156
        spacing: 14
        component Answer: Slant {
            id: answer
            property string text
            property bool strong: false
            signal clicked
            lean: 0
            width: said.implicitWidth + (root.small ? 24 : 40)
            height: 42
            Rectangle { anchors.fill: parent; antialiasing: true; color: answer.strong || near.containsMouse ? root.c.bg : "transparent"; border { width: 3; color: root.c.bg } }
            Mono { id: said; t: root.t; up: true; anchors.centerIn: parent; text: answer.text; color: answer.strong || near.containsMouse ? root.c.fg : root.c.bg; font.bold: true }
            MouseArea { id: near; anchors.fill: parent; hoverEnabled: true; onClicked: answer.clicked() }
        }
        Answer { text: "no · esc"; strong: true; onClicked: Switches.answer(false) }
        Answer { text: root.words[2] + (root.small ? "" : " · y"); onClicked: Switches.answer(true) }
    }
}
