import QtQuick
import QtQuick.Effects

// The hour as in Clock.qml, for the lock screen, which uses no service: cut out of the figure, or (`flat`) plain in one colour.
Item {
    id: root
    required property var t
    property string hours: "23"
    property string minutes: "08"
    property string half                  // am or pm
    property bool flat: false
    property color ink
    property color core
    property real wide: 726
    property real high: 234
    readonly property real em: Math.min(wide / 3.24, high * 0.97)
    readonly property string all: hours + minutes
    readonly property real begin: (wide - (all.length * 0.755 + 0.18) * em) / 2
    width: wide; height: high

    Item {
        id: numbers
        anchors.fill: parent
        visible: root.flat
        layer.enabled: !root.flat
        Repeater {
            model: root.all.length
            Text {
                id: digit
                required property int index
                readonly property int from: index + 4 - root.all.length      // 0 to 3, "7:05" begins with the second
                x: root.begin + (index * 0.755 + (index < root.hours.length ? 0 : 0.18)) * root.em
                y: (root.high - height) / 2 + [0.04, -0.05, 0.03, -0.05][from] * root.em
                width: 0.755 * root.em
                horizontalAlignment: Text.AlignHCenter
                text: root.all[index]
                color: root.ink
                font { family: root.t.fonts.display; pixelSize: Math.max(1, Math.round(root.em)) }
                TextMetrics { id: black; font: digit.font; text: digit.text }
                // A wide one, such as 5 or 8, gets narrower than the rest: else it touches the next.
                transform: [Scale { origin { x: 0.377 * root.em; y: height / 2 } xScale: Math.min(0.92, 0.7 * root.em / Math.max(1, black.tightBoundingRect.width)); yScale: from % 2 ? 1.16 : 1.06 }, Rotation { origin { x: 0.377 * root.em; y: height / 2 } angle: [-3, 2, -2, 3][from] }]
            }
        }
    }
    Item {
        id: light
        anchors.fill: parent
        visible: false
        layer.enabled: !root.flat
        Rectangle { anchors.fill: parent; color: Qt.lighter(root.core, 1.16) }
        Grain { anchors.fill: parent; much: 0.5 }
    }
    MultiEffect { visible: !root.flat; anchors.fill: parent; source: light; maskEnabled: true; maskSource: numbers; maskThresholdMin: 0.5; maskSpreadAtMin: 1 }
    Big { t: root.t; x: root.begin + (root.all.length * 0.755 - 0.32) * root.em - width; y: root.high * 0.98; size: Math.max(24, Math.round(root.em * 0.2)); text: root.half; color: root.flat ? root.ink : Qt.lighter(root.core, 1.16) }
}
