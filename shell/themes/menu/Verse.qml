import QtQuick
import qs.core
import qs.services

// The words of the song: the line that is sung as large as a title, the one after it small below. The place keeps its
// height, so nothing jumps from line to line.
Item {
    id: root
    required property var t
    property color ink: t.dark.fg
    property color faint: t.dark.muted
    property int lines: 2
    readonly property real slot: 1.17 * 48 * lines
    readonly property real broad: width - 0.1405 * slot
    readonly property bool sung: Lyrics.line !== ""
    readonly property bool japanese: /[\u3040-\u30ff\u4e00-\u9fff]/.test(Lyrics.line)
    property real late: 0           // 1 to 0 while a new line slides in
    height: slot + 44

    Connections { target: Lyrics; enabled: root.visible && Look.motion !== "none"; function onLineChanged() { slide.restart() } }
    NumberAnimation { id: slide; target: root; property: "late"; from: 1; to: 0; duration: 180; easing.type: Easing.OutQuad }

    // As large as its lines allow: Qt cuts before it shrinks.
    TextMetrics { id: natural; font { family: words.font.family; weight: words.font.weight; capitalization: words.font.capitalization; pixelSize: 64 } text: Lyrics.line }
    Slant {
        lean: 0.1405
        x: lean * height / 2 + 48 * root.late
        y: root.slot - height
        width: root.broad; height: words.height
        opacity: 1 - root.late
        visible: root.sung
        Display {
            id: words
            t: root.t
            width: parent.width
            wrapMode: Text.Wrap
            maximumLineCount: root.lines
            elide: Text.ElideRight
            lineHeight: root.japanese ? 0.82 : 0.78
            text: Lyrics.line
            color: root.ink
            font {
                family: root.japanese ? "Noto Sans CJK JP" : root.t.fonts.display
                weight: root.japanese ? Font.Black : Font.Normal
                pixelSize: natural.advanceWidth <= root.broad ? 64 : Math.max(40, Math.min(48, 64 * root.lines * 0.8 * root.broad / natural.advanceWidth))
            }
        }
    }
    Row {
        visible: !root.sung
        y: root.slot - height
        spacing: 14
        Text { text: "音だけ"; color: root.faint; font { family: "Noto Sans CJK JP"; weight: Font.Black; pixelSize: 40 } }
        Text { anchors.bottom: parent.bottom; anchors.bottomMargin: 12; text: "only the music"; color: root.faint; font { family: root.t.fonts.mono; pixelSize: 16 } }
    }
    Text {
        y: root.slot + 14
        width: root.width
        elide: Text.ElideRight
        maximumLineCount: 1
        textFormat: Text.PlainText
        text: Lyrics.next
        color: root.faint
        font { family: root.t.fonts.mono; pixelSize: 18 }
    }
}
