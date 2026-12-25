import QtQuick
import qs.core
import qs.services

// The second yes: for the VPN, the way out and the power. The screen is torn open for it, far from the place that was clicked, so
// a double click does not answer. `small`: in a list above the bar.
Item {
    id: root
    required property var t
    property bool small: false
    readonly property var c: t.dark
    readonly property var words: ({
        vpn: ["vpn off?", "your real address becomes visible at once", "yes, turn it off"],
        suspend: ["sleep?", Switches.here.some(s => s.name === "awake" && s.on) ? "stay awake is on: the computer will refuse" : "the screen locks first", "yes, sleep"],
        logout: ["log out?", "every program closes, what is not saved is lost", "yes, log out"],
        reboot: ["restart?", "what is not saved is lost, downloads stop", "yes, restart"],
        poweroff: ["shut down?", "what is not saved is lost, downloads stop", "yes, shut down"]
    })[Switches.ask] ?? ["", "", ""]
    readonly property int cast: Look.light ? 0 : 3
    visible: Switches.ask !== ""
    height: small ? 186 : 380

    Rectangle { anchors { fill: parent; topMargin: root.small ? -4 : -14; bottomMargin: anchors.topMargin } color: Look.light ? root.c.tape : "#000000" }
    Rectangle { anchors.fill: parent; color: root.c.void }
    Rip { visible: !root.small; t: root.t; dark: Look.light; y: -13; width: parent.width; height: 12; row: 2; from: 420 }
    Rip { visible: !root.small; t: root.t; dark: Look.light; y: parent.height + 1; width: parent.width; height: 12; row: 5; from: 1300 }
    MouseArea { anchors.fill: parent }
    Column {
        x: root.small ? 18 : 96
        anchors.verticalCenter: parent.verticalCenter
        spacing: root.small ? 6 : 14
        Dot { t: root.t; text: root.words[0]; color: root.c.ink; cast: Look.light ? 0 : root.small ? 4 : 8; font.pixelSize: root.small ? 48 : 144; height: root.small ? 54 : 150 }
        Dot { t: root.t; height: root.small ? 30 : 48; text: root.words[1]; color: root.c.ink; cast: root.cast; font.pixelSize: root.small ? 20 : 32 }
        Row {
            spacing: 18
            Key { t: root.t; ink: root.c.ink; back: root.c.void; size: root.small ? 22 : 32; button: true; on: true; text: "no · esc"; onClicked: Switches.answer(false) }
            Key { t: root.t; ink: root.c.ink; back: root.c.void; size: root.small ? 22 : 32; button: true; text: root.words[2] + (root.small ? "" : " · y"); onClicked: Switches.answer(true) }
        }
    }
}
