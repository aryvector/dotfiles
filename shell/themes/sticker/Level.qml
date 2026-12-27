import QtQuick

// A sign, a name, the number, and below them the bar code that fills up. A click on the sign mutes.
Item {
    id: root
    required property var t
    required property var c
    property string label
    property string detail         // where it goes, a click shows the others
    property string sign: "sound"
    property var app: null         // a program: its sticker instead of the sign
    property real value: 0
    property bool muted: false
    property bool mutes: false
    property string note           // stands there instead of the bars while nobody knows the number
    property real tall: 40
    signal moved(real value)
    signal mute
    signal more
    width: parent?.width ?? 0
    height: 52 + tall
    readonly property real part: Math.max(0, Math.min(1, value || 0))
    readonly property color ink: muted ? c.muted : c.fg

    Emblem { visible: !!root.app; x: -4; y: -2; width: 40; t: root.t; app: root.app ?? ({ emblem: "", name: " " }) }
    Sign { visible: !root.app; y: 6; size: 24; name: root.muted && root.sign === "sound" ? "mute" : root.sign; color: root.ink }
    Txt { id: name; t: root.t; x: root.app ? 44 : 36; height: 36; verticalAlignment: Text.AlignVCenter; width: Math.min(implicitWidth, number.x - x - 12); text: root.label; color: root.ink; font { strikeout: root.muted; underline: over.containsMouse } }
    MouseArea { id: over; x: -8; y: -4; width: name.x + name.width + 12; height: 42; enabled: root.mutes; hoverEnabled: enabled; onClicked: root.mute() }
    Txt {
        t: root.t
        visible: root.detail && width > 60
        x: name.x + name.width + 12; height: 38; verticalAlignment: Text.AlignVCenter
        width: Math.min(implicitWidth, number.x - x - 12)
        text: root.detail
        color: out.containsMouse ? root.c.fg : root.c.muted
        font { pixelSize: 19; underline: out.containsMouse }
        MouseArea { id: out; anchors.fill: parent; hoverEnabled: true; onClicked: root.more() }
    }
    Big { id: number; t: root.t; anchors.right: parent.right; height: 36; verticalAlignment: Text.AlignVCenter; text: root.note ? "" : root.muted ? "off" : Math.round(100 * root.value); color: root.ink; font.pixelSize: 28 }
    Txt { t: root.t; visible: root.note; x: 36; y: 42; width: parent.width - x; text: root.note; color: root.c.muted; font.pixelSize: 19 }
    Code { visible: !root.note; y: 40; width: parent.width; height: root.tall; seed: 74 + root.label.length; part: root.part; ink: root.muted ? root.c.muted : root.c.acc; rest: root.c.rest }
    MouseArea {
        visible: !root.note
        y: 34; width: parent.width; height: root.tall + 14
        preventStealing: true
        function go(x) { root.moved(Math.round(100 * Math.max(0, Math.min(1, x / width))) / 100) }
        onPressed: event => go(event.x)
        onPositionChanged: event => go(event.x)
        onWheel: event => root.moved(Math.max(0, Math.min(Math.max(1, root.value), root.value + (event.angleDelta.y > 0 ? 0.05 : -0.05))))
    }
}
