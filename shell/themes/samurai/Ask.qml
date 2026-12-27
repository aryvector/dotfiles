import QtQuick
import qs.services
import "kit.js" as Kit

// The second yes: for the VPN and for the power. It stands away from the place that was clicked, so a double click does not answer.
Item {
    id: root
    required property var s
    readonly property var words: ({
        vpn: ["vpn off?", "Your real address becomes visible at once.", "yes, turn it off"],
        suspend: ["sleep?", Switches.here.some(s => s.name === "awake" && s.on) ? "Stay awake is on: the computer will refuse." : "The screen locks first.", "yes, sleep"],
        logout: ["log out?", "Every program is closed. What is not saved is lost.", "yes, log out"],
        reboot: ["restart?", "What is not saved is lost, downloads stop.", "yes, restart"],
        poweroff: ["shut down?", "What is not saved is lost, downloads stop.", "yes, shut down"]
    })[Switches.ask] ?? ["", "", ""]
    visible: Switches.ask !== ""
    implicitWidth: 520
    implicitHeight: 210
    Draw {
        anchors.fill: parent
        pad: 30
        on: root.s
        draw: (c, w, h) => {
            Kit.claw(c, w + 20, h - 10, -26, h + 14, 34, 16);
            Kit.sheet(c, [[26, 0], [w, 0], [w, h - 30], [w - 26, h], [0, h], [0, 26]], root.s.sheet2, () => Kit.poly(c, [[0, 0], [w, 0], [w, 8], [0, 8]], Kit.C.red));
        }
    }
    MouseArea { anchors.fill: parent }
    Big { x: 30; base: 66; s: root.s; font.pixelSize: 44; text: root.words[0] }
    Mono { x: 30; base: 102; width: parent.width - 60; s: root.s; color: root.s.sub; text: root.words[1] }
    Row {
        x: 26; y: 140
        spacing: 8
        Btn { s: root.s; height: 42; on: true; text: "no, esc"; onClicked: Switches.answer(false) }
        Btn { s: root.s; height: 42; text: root.words[2]; onClicked: Switches.answer(true) }
    }
}
