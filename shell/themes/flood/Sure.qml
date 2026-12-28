import QtQuick
import qs.services

// The second yes, for the VPN and for the power, in a list over the bar. It stands away from the place that was clicked, so a
// double click does not answer.
Item {
    id: root
    required property var t
    required property var c
    readonly property var words: ({
        vpn: ["turn the vpn off?", "Your real address becomes visible at once.", "turn it off"],
        suspend: ["sleep?", Switches.here.some(s => s.name === "awake" && s.on) ? "Stay awake is on, so this will not work." : "The screen locks first.", "sleep"],
        logout: ["log out?", "Every program closes and unsaved work is lost.", "log out"],
        reboot: ["restart?", "Unsaved work is lost and downloads stop.", "restart"],
        poweroff: ["shut down?", "Unsaved work is lost and downloads stop.", "shut down"]
    })[Switches.ask] ?? ["", "", ""]
    visible: Switches.ask !== ""
    height: inside.height + 24
    Sheet { anchors.fill: parent; fill: root.c.bg; MouseArea { anchors.fill: parent } }
    Eye { x: 6; y: 16; c: root.c; r: 34; count: 4; socket: true }
    Column {
        id: inside
        x: 96; y: 12
        width: parent.width - 104
        spacing: 8
        Big { t: root.t; width: parent.width; size: 32; text: root.words[0]; color: root.c.fg }
        Say { t: root.t; width: parent.width; wrapMode: Text.Wrap; text: root.words[1]; color: root.c.fg }
        Row {
            topPadding: 10
            spacing: 14
            Press { t: root.t; c: root.c; main: true; text: "no"; onClicked: Switches.answer(false) }
            Press { t: root.t; c: root.c; text: root.words[2]; onClicked: Switches.answer(true) }
        }
    }
}
