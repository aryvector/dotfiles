import QtQuick
import qs.services

// The second yes: for the VPN and for the power. It stands away from the place that was clicked, so a double click does not answer.
Frame {
    id: root
    readonly property var words: ({
        vpn: ["vpn off?", "Your real address becomes visible at once.", "yes, turn it off"],
        suspend: ["sleep?", Switches.here.some(s => s.name === "awake" && s.on) ? "Stay awake is on: the computer will refuse." : "The screen locks first.", "yes, sleep"],
        logout: ["log out?", "Every program is closed. What is not saved is lost.", "yes, log out"],
        reboot: ["restart?", "What is not saved is lost, downloads stop.", "yes, restart"],
        poweroff: ["shut down?", "What is not saved is lost, downloads stop.", "yes, shut down"]
    })[Switches.ask] ?? ["", "", ""]
    visible: Switches.ask !== ""
    height: 232
    crumbs: ["control", "are you sure"]
    MouseArea { z: -1; anchors.fill: parent }
    Serif { x: 24; y: 18; s: root.s; font.pixelSize: 44; text: root.words[0] }
    Mono { x: 24; y: 80; width: parent.width - 48; s: root.s; color: root.s.muted; font.pixelSize: 16; text: root.words[1] }
    Row {
        x: 24; y: 130
        spacing: 12
        Pill { s: root.s; height: 38; on: true; text: "no · esc"; onClicked: Switches.answer(false) }
        Pill { s: root.s; height: 38; text: root.words[2]; onClicked: Switches.answer(true) }
    }
}
