import QtQuick
import qs.services

// The second yes: for the VPN and for the power. It stands away from the place that was clicked, so a double click does not answer.
Slant {
    id: root
    required property var t
    property bool small: false           // in a list under the bar
    readonly property var c: t.now
    readonly property string about: Switches.ask
    // Kept while it closes.
    readonly property var words: ({
        vpn: ["vpn off?", "Your real address becomes visible at once.", "yes, turn it off"],
        suspend: ["sleep?", Switches.here.some(s => s.name === "awake" && s.on) ? "Stay awake is on: the computer will refuse." : "The screen locks first.", "yes, sleep"],
        logout: ["log out?", "Every program is closed. What is not saved is lost.", "yes, log out"],
        reboot: ["restart?", "What is not saved is lost, downloads stop.", "yes, restart"],
        poweroff: ["shut down?", "What is not saved is lost, downloads stop.", "yes, shut down"]
    })[about] ?? ["", "", ""]
    visible: about !== ""
    height: 218

    Rectangle { x: -14; y: 14; width: parent.width; height: parent.height; antialiasing: true; color: root.c.deep }
    Rectangle { anchors.fill: parent; antialiasing: true; color: root.c.acc; border { width: 4; color: root.c.black } }
    MouseArea { anchors.fill: parent }
    Display { t: root.t; x: 44; y: 28; text: root.words[0]; color: root.c.black; font.pixelSize: root.small ? 64 : 80 }
    Mono { t: root.t; up: true; x: 44; y: 118; text: root.words[1]; color: root.c.black; font { pixelSize: root.small ? 13 : 16; bold: true } }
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
            Rectangle { anchors.fill: parent; antialiasing: true; color: answer.strong || near.containsMouse ? root.c.black : "transparent"; border { width: 3; color: root.c.black } }
            Mono { id: said; t: root.t; up: true; anchors.centerIn: parent; text: answer.text; color: answer.strong || near.containsMouse ? root.c.white : root.c.black; font.bold: true }
            MouseArea { id: near; anchors.fill: parent; hoverEnabled: true; onClicked: answer.clicked() }
        }
        Answer { text: "no · esc"; strong: true; onClicked: Switches.answer(false) }
        Answer { text: root.words[2] + (root.small ? "" : " · y"); onClicked: Switches.answer(true) }
    }
}
