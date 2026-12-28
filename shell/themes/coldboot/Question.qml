import QtQuick
import qs.services

// The second yes: for the VPN and for the power. It stands away from the place that was clicked, so a double click does not
// answer. "Off" asks here what is meant: shut down, restart or log out.
Win {
    id: root
    readonly property string about: Switches.ask
    readonly property var words: ({
        vpn: ["Turn the VPN off?", "Your real address becomes visible at once.", "Turn it off"],
        suspend: ["Go to sleep?", Switches.here.some(s => s.name === "awake" && s.on) ? "Stay awake is on, so this will not work." : "The screen locks first.", "Sleep"],
        logout: ["Log out now?", "Every program closes. What is not saved is lost.", "Log out"],
        reboot: ["Restart now?", "What is not saved is lost, and downloads stop.", "Restart"],
        poweroff: ["Shut down now?", "What is not saved is lost, and downloads stop.", "Shut down"]
    })[about] ?? ["", "", ""]
    visible: about !== ""
    active: true
    title: about === "vpn" ? "VPN" : about === "suspend" ? "Sleep" : "Off"
    buttons: [["close", () => Switches.answer(false)]]
    width: 760; height: 292
    MouseArea { anchors.fill: parent }
    Art { x: 22; y: 26; name: root.about === "poweroff" ? "power" : root.about === "reboot" ? "again" : root.about === "logout" ? "out" : root.about === "suspend" ? "sleep" : "shield" }
    Mono { t: root.t; x: 122; y: 24; width: parent.width - 140; bold: true; text: root.words[0]; color: root.c.fg }
    Mono { t: root.t; x: 122; y: 64; width: parent.width - 140; wrapMode: Text.Wrap; maximumLineCount: 2; lineHeight: 38; lineHeightMode: Text.FixedHeight; text: root.words[1]; color: root.c.fg }
    Row {
        x: 16; y: parent.height - 66
        spacing: 10
        visible: root.about === "poweroff"
        Press { t: root.t; c: root.c; text: "Log out"; onClicked: Switches.question("logout") }
        Press { t: root.t; c: root.c; text: "Restart"; onClicked: Switches.question("reboot") }
    }
    Row {
        anchors { right: parent.right; rightMargin: 14 }
        y: parent.height - 66
        spacing: 10
        Press { t: root.t; c: root.c; text: "No"; bold: true; dots: true; onClicked: Switches.answer(false) }
        Press { t: root.t; c: root.c; text: root.words[2]; onClicked: Switches.answer(true) }
    }
}
