import QtQuick

// A field to type in: a black groove, and the green cursor.
Lean {
    id: root
    required property var s
    property alias text: entry.text
    property string hint
    property bool secret: false
    property string button            // the key that sends it
    signal accepted(string text)
    signal gone
    signal typed
    function clear() { entry.clear() }
    function take() { entry.forceActiveFocus() }
    readonly property bool active: entry.activeFocus
    implicitHeight: 46
    by: 10
    fill: s.well
    edge: entry.activeFocus ? s.acc : s.rest
    line: 1.8
    TextInput {
        id: entry
        anchors { fill: parent; leftMargin: 26; rightMargin: cap.visible ? cap.width + 24 : 22 }
        verticalAlignment: TextInput.AlignVCenter
        clip: true
        echoMode: root.secret ? TextInput.Password : TextInput.Normal
        passwordMaskDelay: 0
        passwordCharacter: "◆"
        inputMethodHints: root.secret ? Qt.ImhSensitiveData | Qt.ImhHiddenText | Qt.ImhNoPredictiveText : Qt.ImhNone
        color: root.s.fg
        selectionColor: root.s.acc
        selectedTextColor: root.s.onRed
        font { family: root.s.mono; pixelSize: 17 }
        cursorDelegate: Rectangle { visible: entry.activeFocus; width: 9; color: root.s.caret }
        onAccepted: root.accepted(text)
        onTextEdited: root.typed()
        Keys.onEscapePressed: root.gone()
    }
    Mono { visible: !entry.text; x: 38; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 60; s: root.s; color: root.s.muted; text: root.hint }
    Key { id: cap; visible: !!root.button; anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter } s: root.s; text: root.button; MouseArea { anchors.fill: parent; onClicked: root.accepted(entry.text) } }
}
