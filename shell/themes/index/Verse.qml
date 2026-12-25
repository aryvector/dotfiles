import QtQuick
import qs.core
import qs.services

// The words of the song: the line that is sung as you read it, the one after it in grey below. The place keeps its height,
// so nothing jumps from line to line.
Item {
    id: root
    required property var s
    property int large: 52           // of a line that fits, and of one that needs two
    property int small: 40
    property int after: 23
    readonly property string face: /[\u3040-\u30ff\u4e00-\u9fff]/.test(Lyrics.line) ? s.kanji : s.serif
    readonly property real slot: 2.45 * small
    height: slot + 1.7 * after

    TextMetrics { id: natural; font { family: root.face; pixelSize: root.large } text: Lyrics.line }
    Serif {
        id: line
        width: root.width; height: root.slot
        verticalAlignment: Text.AlignVCenter
        s: root.s
        color: Lyrics.line ? root.s.fg : root.s.muted
        wrapMode: Text.Wrap
        maximumLineCount: 2
        lineHeight: 0.92
        font { family: root.face; pixelSize: natural.advanceWidth < root.width - 4 ? root.large : root.small }
        text: Lyrics.line || "only the music."
        onTextChanged: if (root.visible && Look.motion !== "none") fade.restart()
        NumberAnimation on opacity { id: fade; running: false; from: 0; to: 1; duration: 220 }
    }
    Serif { y: root.slot + 2; width: root.width; s: root.s; color: root.s.muted; font.pixelSize: root.after; text: Lyrics.next; maximumLineCount: 1 }
}
