import QtQuick
import "cut.js" as Shapes

// A name as in the opening titles: every letter stands a little askew. One that is too long, or in another script, stands plain.
Item {
    id: root
    required property var t
    property string text
    property int size: 44
    property color ink
    property real most: 100000        // how wide it may be
    property real wild: 1             // how far askew
    readonly property bool askew: /^[ -~\u00a0-\u024f]{1,28}$/.test(text) && whole.advanceWidth <= most
    implicitWidth: Math.min(most, Math.ceil(whole.advanceWidth))
    implicitHeight: Math.round(size * 1.16)
    width: implicitWidth; height: implicitHeight
    TextMetrics { id: whole; text: root.text; font { family: root.t.fonts.display; pixelSize: root.size } }
    Row {
        visible: root.askew
        y: Math.round((root.height - height) / 2)
        Repeater {
            model: root.askew ? [...root.text] : []
            Text {
                id: one
                required property string modelData
                required property int index
                readonly property var stands: Shapes.letter(index * 977 + modelData.charCodeAt(0) * 31)
                text: modelData
                color: root.ink
                font: whole.font
                transform: [
                    Scale { origin { x: one.width / 2; y: one.height * 0.7 } xScale: 1 + (one.stands.wide - 1) * root.wild; yScale: 1 + (one.stands.high - 1) * root.wild },
                    Rotation { origin { x: one.width / 2; y: one.height / 2 } angle: one.stands.turn * root.wild },
                    Translate { y: one.stands.up * root.size * root.wild }
                ]
            }
        }
    }
    Text { visible: !root.askew; width: root.width; anchors.verticalCenter: parent.verticalCenter; text: root.text; textFormat: Text.PlainText; elide: Text.ElideRight; color: root.ink; font: whole.font }
}
