import QtQuick
import qs.core

// A sign, a name, the number, and below them the shark that gets longer. A click on the sign mutes.
Item {
    id: root
    required property var t
    required property var c
    property string label
    property string sign: "sound"
    property real value: 0
    property bool muted: false
    property bool mutes: false
    property string note           // stands there instead of the shark while nobody knows the number
    property real tall: 46
    signal moved(real value)
    signal mute
    width: parent?.width ?? 0
    height: 36 + tall

    Sign { size: 26; name: root.muted && root.mutes ? root.sign === "sound" ? "mute" : root.sign : root.sign; color: root.muted ? root.c.muted : root.c.fg }
    Txt {
        t: root.t
        x: 36; y: 0
        width: number.x - x - 12
        text: root.label
        color: root.c.fg
        font { pixelSize: 20; strikeout: root.muted; underline: name.containsMouse }
    }
    MouseArea { id: name; x: -8; y: -6; width: 260; height: 34; enabled: root.mutes; hoverEnabled: enabled; onClicked: root.mute() }
    Big { id: number; t: root.t; anchors.right: parent.right; y: -2; text: root.note ? "" : root.muted ? "muted" : Math.round(100 * root.value); color: root.muted ? root.c.muted : root.c.fg; font.pixelSize: 25 }
    Txt { t: root.t; visible: root.note; x: 36; y: 38; text: root.note; color: root.c.muted; font.pixelSize: 19 }
    Shark { visible: !root.note; t: root.t; c: root.c; light: Look.light; y: 36; width: parent.width; height: root.tall; value: root.value; asleep: root.muted; slides: true; onMoved: v => root.moved(v) }
}
