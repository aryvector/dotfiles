import QtQuick
import qs.services

// The second yes, for the VPN and for the power, in a list below the bar. It stands away from the place that was clicked, so a
// double click does not answer.
Item {
    id: root
    required property var t
    required property var c
    readonly property var words: ({
        vpn: ["Turn the VPN off?", "Your real address becomes visible at once.", "Turn it off"],
        suspend: ["Sleep?", Switches.here.some(s => s.name === "awake" && s.on) ? "Stay awake is on, so this will not work." : "The screen locks first.", "Sleep"],
        logout: ["Log out?", "Every program closes and unsaved work is lost.", "Log out"],
        reboot: ["Restart?", "Unsaved work is lost and downloads stop.", "Restart"],
        poweroff: ["Shut down?", "Unsaved work is lost and downloads stop.", "Shut down"]
    })[Switches.ask] ?? ["", "", ""]
    visible: Switches.ask !== ""
    height: inside.height + 28
    Rectangle { anchors.fill: parent; color: root.c.bg; MouseArea { anchors.fill: parent } }
    Art { x: 8; y: 18; name: "message" }
    Column {
        id: inside
        x: 100; y: 14
        width: parent.width - 108
        spacing: 12
        Mono { t: root.t; width: parent.width; bold: true; wrapMode: Text.Wrap; text: root.words[0]; color: root.c.fg }
        Mono { t: root.t; width: parent.width; wrapMode: Text.Wrap; lineHeightMode: Text.FixedHeight; lineHeight: 38; text: root.words[1]; color: root.c.fg }
        Row {
            topPadding: 6
            spacing: 12
            Press { t: root.t; c: root.c; bold: true; text: "No (esc)"; onClicked: Switches.answer(false) }
            Press { t: root.t; c: root.c; text: root.words[2]; onClicked: Switches.answer(true) }
        }
    }
}
