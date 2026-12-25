import QtQuick

// A castellation of the card: one block for each day of the month, or each hour of the day.
// blocks: [{ text, past, now, mark (a word under the hour), at (0 to 1, where in the block it is) }]; filled: how much of the block `now` is over.
Row {
    id: root
    property var t
    property var c
    property var blocks: []
    property real filled: 1
    height: 44
    Repeater {
        model: root.blocks
        Rectangle {
            id: block
            required property var modelData
            required property int index
            readonly property bool odd: index % 2 === 0
            width: root.width / root.blocks.length; height: root.height
            color: modelData.now ? root.c.hour : modelData.past ? odd ? root.c.pastOdd : root.c.past : odd ? root.c.castOdd : root.c.cast
            border { width: modelData.mark ? 3 : 0; color: root.c.fg }
            Rectangle { visible: block.modelData.now; width: parent.width * root.filled; height: parent.height; color: root.c.acc }
            Rectangle { visible: !!block.modelData.mark; x: Math.min(parent.width - 7, 3 + (parent.width - 6) * (block.modelData.at ?? 0)); width: 4; height: 12; color: root.c.accText }
            Row {
                anchors.centerIn: parent
                spacing: 4
                Mono {
                    id: number
                    t: root.t
                    text: block.modelData.text
                    color: block.modelData.now ? root.filled > 0.62 ? "#111111" : root.c.onHour : block.modelData.past ? root.c.onPast : block.modelData.mark ? root.c.fg : root.c.muted
                    // Half on the light, half off it: the digits keep a dark edge.
                    style: block.modelData.now && root.filled < 1 && root.filled <= 0.62 ? Text.Outline : Text.Normal
                    styleColor: "#000000"
                    font { pixelSize: 20; bold: true }
                }
                Mono { t: root.t; visible: text && block.width > 90; anchors.baseline: number.baseline; text: block.modelData.mark ?? ""; color: block.modelData.past ? root.c.onPast : root.c.fg; font { pixelSize: 16; letterSpacing: -0.4 } }
            }
        }
    }
}
