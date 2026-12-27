import QtQuick

// Her text box: a tag, a line in her hand, a small line under it, and round buttons on its lower edge.
Item {
    id: root
    required property var t
    required property var c
    property string who
    property real hearts: -1
    property string line
    property string small
    property string corner
    property var rounds: []        // [[what, function], …]
    property int rows: 2           // of the large hand; what does not fit is written smaller
    readonly property int need: 2 * Math.round(((big.visible ? big.height : less.height) + 44 + (small ? 40 : 12)) / 2)
    height: Math.max(184, need)
    Paper { anchors.fill: parent }
    Tag { x: 40; y: -36; c: root.c; text: root.who; hearts: root.hearts; most: root.width - 80 }
    Hand {
        id: big
        readonly property bool fits: lineCount <= root.rows && !truncated
        visible: fits
        x: 52; y: 30
        width: root.width - 90
        wrapMode: Text.Wrap; maximumLineCount: root.rows
        lineHeight: 54; lineHeightMode: Text.FixedHeight
        size: 24; text: root.line; color: root.c.paperFg
    }
    Hand {
        id: less
        visible: !big.visible
        x: 52; y: 28
        width: root.width - 90
        wrapMode: Text.Wrap; maximumLineCount: Math.floor((root.height - 70) / 42)
        lineHeight: 42; lineHeightMode: Text.FixedHeight
        size: 18; text: root.line; color: root.c.paperFg
    }
    Mono { t: root.t; x: 54; y: root.height - 40; width: root.width - 90 - 66 * root.rounds.length; text: root.small; color: root.c.paperSoft }
    Mono { t: root.t; anchors { right: parent.right; rightMargin: 28 } y: 8; text: root.corner; color: root.c.paperSoft }
    Row {
        anchors { right: parent.right; rightMargin: 26 }
        y: root.height - 28
        spacing: 14
        Repeater { model: root.rounds; Round { required property var modelData; c: root.c; what: modelData[0]; onClicked: modelData[1]() } }
    }
}
