import QtQuick
import QtQuick.Effects
import qs.services

// The second yes, for the VPN and for the power: a label of its own, away from the place that was clicked, so a double click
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
    RectangularShadow { anchors.fill: parent; offset.y: 8; blur: 22; color: "#7714183a" }
    Rectangle { anchors.fill: parent; color: root.c.orange }
    Slap { t: root.t; light: root.light; name: Switches.ask === "vpn" ? "vpn" : "night"; anchors.right: parent.right; anchors.rightMargin: 22; y: -20; width: 116; rotation: 7 }
    Big { t: root.t; x: 30; y: 26; width: parent.width - 180; text: root.words[0]; color: root.c.ink; font.pixelSize: 40 }
    Txt { t: root.t; x: 30; y: 88; width: parent.width - 60; text: root.words[1]; color: root.c.ink; wrapMode: Text.Wrap; maximumLineCount: 2 }
    Row {
        x: 30; y: 166
        spacing: 12
        component Answer: Rectangle {
            id: key
            property string text
            property bool on: false
            signal clicked
            width: word.implicitWidth + 40; height: 48
            color: on ? root.c.ink : root.c.paper
            Txt { id: word; t: root.t; anchors.centerIn: parent; text: key.text; color: key.on ? root.c.paper : root.c.ink; font { pixelSize: 21; weight: Font.ExtraBold } }
            MouseArea { anchors.fill: parent; onClicked: key.clicked() }
        }
        Answer { on: true; text: root.width > 460 ? "no, esc" : "no"; onClicked: Switches.answer(false) }
        Answer { text: root.words[2] + (root.width > 460 ? ", y" : ""); onClicked: Switches.answer(true) }
    }
}
