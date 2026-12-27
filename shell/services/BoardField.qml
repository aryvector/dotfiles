import QtQuick

// The field of a Board: put it where the words are to stand and give it a colour and a font.
TextInput {
    id: root
    required property var board
    property string what: "new"          // or "day", "edit"
    visible: board?.typing === what
    function take() { if (visible) { text = board.draft; forceActiveFocus() } else focus = false }      // the keys go back to the board
    onVisibleChanged: take()
    Component.onCompleted: take()
    onTextChanged: if (visible && board.draft !== text) board.draft = text
    Connections { target: root.board ?? null; function onDraftChanged() { if (root.visible && root.text !== root.board.draft) root.text = root.board.draft } }
    Keys.priority: Keys.BeforeItem
    Keys.onPressed: event => event.accepted = root.board.fieldKey(event)
    clip: true
    selectByMouse: true
    maximumLength: 300
}
