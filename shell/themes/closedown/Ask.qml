import QtQuick
import qs.services

// The second yes: for the VPN, the way out and the power, in the lamp in the middle of the screen. It stands away from the place
// that was clicked, so a double click does not answer. `small`: in a list above the bar.
Rectangle {
    id: root
    required property var t
    property bool small: false
    readonly property color ink: "#0a0a08"
    readonly property var words: ({
        vpn: ["vpn off?", "your real address becomes visible at once", "yes, turn it off"],
        suspend: ["sleep?", Switches.here.some(s => s.name === "awake" && s.on) ? "stay awake is on: the computer will refuse" : "the screen locks first", "yes, sleep"],
        logout: ["log out?", "every program closes, what is not saved is lost", "yes, log out"],
        reboot: ["restart?", "what is not saved is lost, downloads stop", "yes, restart"],
        poweroff: ["shut down?", "what is not saved is lost, downloads stop", "yes, shut down"]
    })[Switches.ask] ?? ["", "", ""]
    visible: Switches.ask !== ""
    width: 680
    height: small ? 200 : width
    radius: small ? 0 : width / 2
    antialiasing: true
    color: "#f1f4e4"
    border { width: small ? 3 : 10; color: ink }

    Rectangle { visible: !root.small; z: -1; anchors { fill: parent; margins: -8 } radius: width / 2; antialiasing: true; color: root.t.dark.acc }
    MouseArea { anchors.fill: parent }
    Column {
        anchors.centerIn: parent
        spacing: root.small ? 8 : 22
        Anton { t: root.t; anchors.horizontalCenter: parent.horizontalCenter; text: root.words[0]; color: root.ink; font { pixelSize: root.small ? 64 : 136; capitalization: Font.AllUppercase; letterSpacing: 1 } }
        Mono { t: root.t; anchors.horizontalCenter: parent.horizontalCenter; height: 30; text: root.words[1]; color: root.ink; font { pixelSize: root.small ? 15 : 20; bold: true } }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 16
            Key { t: root.t; ink: root.ink; size: root.small ? 17 : 22; button: true; on: true; text: "no · esc"; onClicked: Switches.answer(false) }
            Key { t: root.t; ink: root.ink; size: root.small ? 17 : 22; button: true; text: root.words[2] + (root.small ? "" : " · y"); onClicked: Switches.answer(true) }
        }
    }
}
