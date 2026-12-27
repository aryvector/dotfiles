import QtQuick
import qs.core
import qs.services

// The second yes, for the VPN and for the power. It stands away from the place that was clicked, so a double click does not answer.
Paper {
    id: root
    required property var t
    readonly property var words: ({
        vpn: ["vpn off?", "your real address becomes visible at once.", "yes, turn it off"],
        suspend: ["sleep?", Switches.here.some(s => s.name === "awake" && s.on) ? "stay awake is on: the computer will refuse." : "the screen locks first.", "yes, sleep"],
        logout: ["log out?", "every program closes, what is not saved is lost.", "yes, log out"],
        reboot: ["restart?", "what is not saved is lost, downloads stop.", "yes, restart"],
        poweroff: ["shut down?", "what is not saved is lost, downloads stop.", "yes, shut down"]
    })[Switches.ask] ?? ["", "", ""]
    visible: Switches.ask !== ""
    height: 190
    seed: 101
    stops: true
    edge: c.acc
    Big { t: root.t; x: 32; y: 24; text: root.words[0]; color: root.c.accText; font.pixelSize: 34 }
    Word { t: root.t; x: 32; y: 72; width: parent.width - 60; text: root.words[1]; color: root.c.fg; font.pixelSize: 19 }
    Row {
        x: 32; y: 116
        spacing: 12
        Push { t: root.t; c: root.c; on: true; size: 21; text: "no, esc"; onClicked: Switches.answer(false) }
        Push { t: root.t; c: root.c; size: 21; text: root.words[2] + (root.width > 500 ? ", y" : ""); onClicked: Switches.answer(true) }
    }
    Art { visible: root.width > 480; t: root.t; night: !Look.light; name: root.visible ? "bun" : ""; x: root.width - (own ? 104 : 128); y: own ? -66 : -56; width: own ? 74 : 108; mirror: true }
}
