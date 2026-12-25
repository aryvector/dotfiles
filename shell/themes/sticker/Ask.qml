import QtQuick
import qs.services

// The second yes, for the VPN and for the power: a pink card. It stands away from the place that was clicked, so a double
// click does not answer.
Item {
    id: root
    required property var t
    readonly property color ink: t.dark.ink
    readonly property var words: ({
        vpn: ["vpn off?", "your real address becomes visible at once.", "yes, turn it off"],
        suspend: ["sleep?", Switches.here.some(s => s.name === "awake" && s.on) ? "stay awake is on: the computer will refuse." : "the screen locks first.", "yes, sleep"],
        logout: ["log out?", "every program closes, what is not saved is lost.", "yes, log out"],
        reboot: ["restart?", "what is not saved is lost, downloads stop.", "yes, restart"],
        poweroff: ["shut down?", "what is not saved is lost, downloads stop.", "yes, shut down"]
    })[Switches.ask] ?? ["", "", ""]
    visible: Switches.ask !== ""
    height: 170
    MouseArea { anchors.fill: parent }
    Rectangle { x: 8; y: 8; width: parent.width; height: parent.height; radius: 18; color: root.t.dark.ink }
    Rectangle { anchors.fill: parent; radius: 18; color: root.t.dark.white }
    Rectangle { anchors { fill: parent; margins: 5 } radius: 14; color: root.t.dark.pink; border { width: 3; color: root.ink } }
    Blink { t: root.t; light: true; anchors { right: parent.right; rightMargin: 14 } y: -44; width: 92; mood: "alert" }
    Mono { t: root.t; x: 26; y: 22; text: root.words[0]; color: root.ink; font { pixelSize: 26; bold: true } }
    Mono { t: root.t; x: 26; y: 62; width: parent.width - 52; text: root.words[1]; color: root.ink; font.pixelSize: 15 }
    Row {
        x: 29; y: 108
        spacing: 16
        component Answer: Rectangle {
            id: answer
            property string text
            property bool strong: false
            signal clicked
            width: says.implicitWidth + 36; height: 38; radius: 19
            readonly property bool full: strong !== over.containsMouse
            color: full ? root.ink : root.t.dark.pink
            border { width: 3; color: root.ink }
            Mono { id: says; t: root.t; anchors.centerIn: parent; text: answer.text; color: answer.full ? root.t.dark.cream : root.ink; font { pixelSize: 15; bold: true } }
            MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: answer.clicked() }
        }
        Answer { text: "no · esc"; strong: true; onClicked: Switches.answer(false) }
        Answer { text: root.words[2] + (root.width > 480 ? " · y" : ""); onClicked: Switches.answer(true) }
    }
}
