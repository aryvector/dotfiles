import QtQuick
import "words.js" as Words

// "a / b / c": the way in muted, the last one in ink. When it gets narrow the last one is cut, and then the way goes.
Row {
    id: root
    required property var s
    property var parts: []
    property bool caret: false       // the mark of what is in front
    property bool strong: true
    property int size: 15
    property real most: 10000
    readonly property bool all: way.implicitWidth + Math.min(160, name.implicitWidth) < most - 12
    Mono {
        id: way
        visible: root.all && text
        s: root.s
        color: root.s.muted
        textFormat: Text.StyledText
        elide: Text.ElideNone
        font.pixelSize: root.size
        text: root.parts.slice(0, -1).map(part => Words.escape(part) + `&nbsp;<font color="${root.s.accText}">/</font>&nbsp;`).join("")
    }
    Mono {
        id: name
        s: root.s
        width: Math.min(implicitWidth, Math.max(1, root.most - (root.all ? way.implicitWidth : 0) - 12))
        color: root.strong ? root.s.fg : root.s.muted
        font.pixelSize: root.size
        text: root.parts[root.parts.length - 1] ?? ""
    }
    Mono { visible: root.caret; s: root.s; color: root.s.accText; font { pixelSize: root.size; bold: true } text: "_" }
}
