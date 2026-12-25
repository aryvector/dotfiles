import QtQuick

// The pages of a month: back and on, and "today" once it is another one.
Row {
    id: root
    required property var k
    required property Item month
    spacing: 6
    Btn { visible: root.month.turn !== 0; k: root.k; height: 26; text: "today"; onClicked: root.month.turn = 0 }
    Repeater {
        model: ["<", ">"]
        Btn { required property string modelData; required property int index; k: root.k; width: 34; height: 26; text: modelData; onClicked: root.month.turn += 2 * index - 1 }
    }
}
