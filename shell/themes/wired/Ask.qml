import QtQuick
import qs.services

// The second yes: for the VPN and for the power. It stands away from the place that was clicked, so a double click does not
// answer.
Frame {
    id: root
    readonly property string about: Switches.ask
    readonly property var words: ({
        vpn: ["vpn off?", "your real address becomes visible at once.", "yes, turn it off"],
        suspend: ["sleep?", Switches.here.some(s => s.name === "awake" && s.on) ? "stay awake is on, so this will not work." : "the screen locks first.", "yes, sleep"],
        logout: ["log out?", "every program closes and unsaved work is lost.", "yes, log out"],
        reboot: ["restart?", "unsaved work is lost and downloads stop.", "yes, restart"],
        poweroff: ["shut down?", "unsaved work is lost and downloads stop.", "yes, shut down"]
    })[about] ?? ["", "", ""]
    visible: about !== ""
    pad: 24
    Column {
        width: parent.width
        spacing: 14
        Figure { t: root.t; width: parent.width; text: root.words[0]; color: root.c.fg; font.pixelSize: 48 }
        Mono { t: root.t; width: parent.width; wrapMode: Text.Wrap; text: root.words[1]; color: root.c.fg }
        Row {
            topPadding: 6
            spacing: 12
            Press { t: root.t; c: root.c; text: "no · esc"; on: true; onClicked: Switches.answer(false) }
            Press { t: root.t; c: root.c; text: root.words[2] + " · y"; onClicked: Switches.answer(true) }
        }
    }
}
