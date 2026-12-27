import QtQuick

// The time as it is printed on the sheet: worn digits, the hours above the minutes.
Item {
    id: root
    required property var t
    property string time                 // "10:24" or "7:05"
    property string half                 // "", or "am" and "pm"
    property real high: 424              // a digit
    property color ink: "#f3ecdd"
    readonly property real gap: -Math.round(high * 0.0425)
    implicitWidth: Math.max(top.width + (half ? word.implicitWidth + 14 : 0), low.width)
    implicitHeight: 2 * high + gap
    component Line: Row {
        id: line
        property string of
        Repeater {
            model: line.of.split("")
            Image { required property string modelData; height: root.high; width: Math.round(height * implicitWidth / Math.max(1, implicitHeight)); source: root.t.dir + "art/d" + modelData + ".png"; smooth: true; mipmap: true }
        }
    }
    Line { id: top; of: root.time.split(":")[0] }
    Line { id: low; y: root.high + root.gap; of: root.time.split(":")[1] ?? "" }
    Big { id: word; t: root.t; visible: root.half; x: top.width + 14; y: root.high * 0.02; text: root.half; color: root.ink; font.pixelSize: root.high * 0.16; elide: Text.ElideNone }
}
