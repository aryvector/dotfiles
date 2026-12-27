import QtQuick

// The note of a Board, to read and to write in: a click or its key puts the cursor into it.
TextEdit {
    id: root
    required property var board
    readonly property bool writes: board.typing === "note"
    text: Memo.text
    readOnly: !writes
    textFormat: TextEdit.PlainText
    wrapMode: TextEdit.Wrap
    selectByMouse: writes
    onWritesChanged: if (writes) { forceActiveFocus(); cursorPosition = length } else { focus = false; text = Qt.binding(() => Memo.text) }
    onTextChanged: if (writes && board.draft !== text) board.draft = text
    Keys.priority: Keys.BeforeItem
    Keys.onPressed: event => event.accepted = root.writes && root.board.fieldKey(event)
    MouseArea { anchors.fill: parent; enabled: !root.writes; cursorShape: Qt.IBeamCursor; onClicked: root.board.note() }
}
