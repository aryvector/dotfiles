import QtQuick
import qs.services

// The second yes, for the VPN and for the power: a slip in the colour of the band. It stands away from the place that was
// clicked, so a double click does not answer.
Rectangle {
    id: root
    required property var t
    readonly property color ink: t.dark.onObi
    readonly property var words: ({
        vpn: ["VPN off?", "Your real address becomes visible at once.", "yes, turn it off"],
        suspend: ["Sleep?", Switches.here.some(s => s.name === "awake" && s.on) ? "Stay awake is on: the computer will refuse." : "The screen locks first.", "yes, sleep"],
        logout: ["Log out?", "Every program closes. What is not saved is lost.", "yes, log out"],
        reboot: ["Restart?", "What is not saved is lost, downloads stop.", "yes, restart"],
        poweroff: ["Shut down?", "What is not saved is lost, downloads stop.", "yes, shut down"]
    })[Switches.ask] ?? ["", "", ""]
    visible: Switches.ask !== ""
    height: 214
    color: t.dark.obi
    MouseArea { anchors.fill: parent }
    Dashes { x: 12; upright: true; width: 1; height: parent.height; color: root.ink }
    Serif { t: root.t; x: 40; y: 32; text: root.words[0]; color: root.ink; font { pixelSize: 46; letterSpacing: -0.9 } }
    Mono { t: root.t; x: 40; y: 96; width: parent.width - 60; wrapMode: Text.Wrap; maximumLineCount: 2; text: root.words[1]; color: root.ink; font.pixelSize: 17 }
    Row {
        x: 40; y: 154
        spacing: 12
        Key { t: root.t; ink: root.ink; faint: root.ink; back: root.t.dark.obi; key: "no · esc"; strong: true; button: true; onClicked: Switches.answer(false) }
        Key { t: root.t; ink: root.ink; faint: root.ink; back: root.t.dark.obi; key: root.words[2] + (root.width > 500 ? " · y" : ""); button: true; onClicked: Switches.answer(true) }
    }
}
