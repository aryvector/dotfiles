import QtQuick
import qs.services

// The second yes, for the VPN and for the power: a pink cushion, away from the place that was clicked, so a double click
// does not answer.
Item {
    id: root
    required property var t
    required property var c
    property bool light: true
    readonly property var words: ({
        vpn: ["vpn off?", "your real address becomes visible at once.", "yes, turn it off"],
        suspend: ["sleep?", Switches.here.some(s => s.name === "awake" && s.on) ? "stay awake is on: the computer will refuse." : "the screen locks first.", "yes, sleep"],
        logout: ["log out?", "every program closes, what is not saved is lost.", "yes, log out"],
        reboot: ["restart?", "what is not saved is lost, downloads stop.", "yes, restart"],
        poweroff: ["shut down?", "what is not saved is lost, downloads stop.", "yes, shut down"]
    })[Switches.ask] ?? ["", "", ""]
    visible: Switches.ask !== ""
    height: 236
    MouseArea { anchors.fill: parent }
    Cushion { anchors.fill: parent; c: root.c; pink: true }
    Sewn { t: root.t; light: root.light; name: "whale"; anchors.right: parent.right; anchors.rightMargin: 30; y: -34; width: 112; height: 108 }
    Big { t: root.t; x: 44; y: 40; text: root.words[0]; color: root.c.fg; font.pixelSize: 42 }
    Txt { t: root.t; x: 44; y: 98; width: parent.width - 88; text: root.words[1]; color: root.c.fg; wrapMode: Text.Wrap; maximumLineCount: 2; font.pixelSize: 21 }
    Row {
        x: 44; y: 158
        spacing: 14
        Pill { t: root.t; c: root.c; on: true; text: root.width > 460 ? "no · esc" : "no"; onClicked: Switches.answer(false) }
        Pill { t: root.t; c: root.c; text: root.words[2] + (root.width > 460 ? " · y" : ""); onClicked: Switches.answer(true) }
    }
}
