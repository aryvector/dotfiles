import QtQuick

// The digits of the counter. The colon is tucked in, and all of them lie on the shadows of all of them.
Item {
    id: root
    property var t
    property var digits                     // [hours, minutes]
    property string half                    // "pm", for a clock of twelve hours
    property real size: 320
    property color ink
    property color cut
    implicitWidth: top.width + (half ? noon.width + 0.03 * size : 0)
    implicitHeight: Math.round(0.8875 * size)
    component Digits: Row {
        id: row
        property color colour
        spacing: Math.round(-0.125 * root.size)
        Repeater {
            model: [root.digits[0], ":", root.digits[1]]
            Dot { required property string modelData; t: root.t; height: root.implicitHeight; text: modelData; color: row.colour; elide: Text.ElideNone; font { pixelSize: root.size; letterSpacing: -6 } }
        }
    }
    Digits { x: Math.round(root.size / 27); y: x; colour: root.cut }
    Digits { id: top; colour: root.ink }
    Dot { id: noon; visible: root.half; t: root.t; x: top.width + 0.03 * root.size; y: 0.1 * root.size; text: root.half; color: root.ink; cut: root.cut; cast: Math.max(1, Math.round(root.size / 90)); font.pixelSize: Math.max(16, Math.round(root.size / 4)) }
}
