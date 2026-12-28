import QtQuick
import qs.services

// The second yes: for the VPN and for the power. It stands away from the place that was clicked, so a double click does not
// answer. "off" asks here what is meant: shut down, restart or log out.
Win {
    id: root
    readonly property string about: Switches.ask
    readonly property var words: ({
        vpn: ["Turn the VPN off?", "Your real address becomes visible at once.", "turn it off"],
        suspend: ["Go to sleep?", Switches.here.some(s => s.name === "awake" && s.on) ? "Stay awake is on, so this will not work." : "The screen locks first.", "sleep"],
        logout: ["Log out now?", "Every program closes. What is not saved is lost.", "log out"],
        reboot: ["Restart now?", "What is not saved is lost, and downloads stop.", "restart"],
        poweroff: ["Shut down now?", "What is not saved is lost, and downloads stop.", "shut down"]
    })[about] ?? ["", "", ""]
    visible: about !== ""
    active: true
    title: about === "vpn" ? "vpn" : about === "suspend" ? "sleep" : "off"
    buttons: [["close", () => Switches.answer(false)]]
    width: 720; height: 312
    MouseArea { anchors.fill: parent }
    Eye { c: root.c; r: 52; count: 4; seed: 6; x: 26; y: 24; socket: root.c.steps !== "" }
    Big { t: root.t; x: 156; y: 20; width: parent.width - 176; size: 34; text: root.words[0]; color: root.c.fg }
    Say { t: root.t; x: 156; y: 72; width: parent.width - 176; wrapMode: Text.Wrap; maximumLineCount: 2; lineHeight: 36; lineHeightMode: Text.FixedHeight; text: root.words[1]; color: root.c.fg }
    Row {
        x: 24; y: parent.height - 76
        spacing: 12
        visible: root.about === "poweroff"
        Press { t: root.t; c: root.c; text: "log out"; onClicked: Switches.question("logout") }
        Press { t: root.t; c: root.c; text: "restart"; onClicked: Switches.question("reboot") }
    }
    Row {
        anchors { right: parent.right; rightMargin: 24 }
        y: parent.height - 76
        spacing: 12
        Press { t: root.t; c: root.c; text: root.words[2]; onClicked: Switches.answer(true) }
        Press { t: root.t; c: root.c; width: 110; text: "no"; main: true; onClicked: Switches.answer(false) }
    }
}
