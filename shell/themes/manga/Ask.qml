import QtQuick
import qs.services

// The second yes, for the VPN and for the power: the computer asks in a balloon. It stands away from the place that was clicked, so a double click does not answer.
Balloon {
    id: root
    readonly property var words: ({
        vpn: ["vpn off?", "Your real address becomes visible at once.", "yes, turn it off"],
        suspend: ["sleep?", Switches.here.some(s => s.name === "awake" && s.on) ? "Stay awake is on: the computer will refuse." : "The screen locks first.", "yes, sleep"],
        logout: ["log out?", "Every program is closed. What is not saved is lost.", "yes, log out"],
        reboot: ["restart?", "What is not saved is lost, downloads stop.", "yes, restart"],
        poweroff: ["shut down?", "What is not saved is lost, downloads stop.", "yes, shut down"]
    })[Switches.ask] ?? ["", "", ""]
    visible: Switches.ask !== ""
    height: 250
    round: 3
    MouseArea { anchors.fill: parent }
    Dela { anchors.horizontalCenter: parent.horizontalCenter; y: 44; s: root.s; color: root.s.black; font.pixelSize: 46; text: root.words[0] }
    Serif { y: 108; width: parent.width; horizontalAlignment: Text.AlignHCenter; s: root.s; color: root.s.black; font.pixelSize: 20; text: root.words[1] }
    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 156
        spacing: 12
        Key { s: root.s; ink: root.s.black; height: 42; on: true; button: true; text: "no · esc"; onClicked: Switches.answer(false) }
        Key { s: root.s; ink: root.s.black; height: 42; button: true; text: root.words[2]; onClicked: Switches.answer(true) }
    }
}
