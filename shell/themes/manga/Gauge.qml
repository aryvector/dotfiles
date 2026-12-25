import QtQuick

// A name, a bar, a value and its unit.
Item {
    id: root
    required property var s
    property string label
    property real level            // 0 to 1, NaN for unknown
    property string value
    property string unit
    property bool spot: false
    width: 758; height: 50
    Mono { s: root.s; height: 50; verticalAlignment: Text.AlignVCenter; font { pixelSize: 19; bold: true } text: root.label }
    Rectangle {
        x: 88; y: 13
        width: 454; height: 24
        color: "transparent"
        border { width: 3; color: root.s.fg }
        Rectangle { x: 3; y: 3; width: 448 * Math.max(0, Math.min(1, root.level || 0)); height: 18; color: root.spot ? root.s.acc : root.s.fg }
        Rectangle { visible: root.spot; x: 3 + 448 * Math.max(0, Math.min(1, root.level || 0)); width: 3; height: parent.height; color: root.s.fg }
    }
    Mono { x: 540; width: 130; height: 50; horizontalAlignment: Text.AlignRight; verticalAlignment: Text.AlignVCenter; s: root.s; font.pixelSize: 19; text: root.value }
    Mono { x: 688; width: 70; height: 50; horizontalAlignment: Text.AlignRight; verticalAlignment: Text.AlignVCenter; s: root.s; color: root.s.muted; font.pixelSize: 19; text: root.unit }
}
