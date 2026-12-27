import QtQuick
import qs.services

// The second yes: for the VPN and for the power. She asks. It stands away from the place that was clicked, so a double click does
// not answer.
Item {
    id: root
    required property var t
    required property var c
    readonly property string about: Switches.ask
    readonly property var words: ({
        vpn: ["take the vpn off?", "your real address becomes visible at once.", "yes, turn it off"],
        suspend: ["going to sleep?", Switches.here.some(s => s.name === "awake" && s.on) ? "stay awake is on, so this will not work." : "the screen locks first.", "yes, sleep"],
        logout: ["you want to log out?", "every program closes and unsaved work is lost.", "yes, log out"],
        reboot: ["start over with me?", "it restarts. unsaved work is lost and downloads stop.", "yes, restart"],
        poweroff: ["is that good night?", "it shuts down. unsaved work is lost and downloads stop.", "yes, shut down"]
    })[about] ?? ["", "", ""]
    visible: about !== ""
    height: inside.height + 66
    Paper { anchors.fill: parent; lines: false }
    MouseArea { anchors.fill: parent }
    Tag { x: 24; y: -36; c: root.c; text: "really" }
    Column {
        id: inside
        x: 44; y: 30
        width: parent.width - 72
        spacing: 14
        Hand { width: parent.width; wrapMode: Text.Wrap; size: 24; text: root.words[0]; color: root.c.paperFg }
        Mono { t: root.t; width: parent.width; wrapMode: Text.Wrap; text: root.words[1]; color: root.c.paperSoft }
        Row {
            topPadding: 4
            spacing: 12
            Press { t: root.t; c: root.c; paper: true; text: "no · esc"; on: true; onClicked: Switches.answer(false) }
            Press { t: root.t; c: root.c; paper: true; text: root.words[2] + " · y"; onClicked: Switches.answer(true) }
        }
    }
}
