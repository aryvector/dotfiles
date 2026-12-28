import QtQuick
import qs.services

// What is behind a switch: the networks, the devices, where the sound goes, the updates. services/PanelLists.qml knows them.
Item {
    id: root
    required property var t
    required property var c
    property string what
    property real most: 900
    property var before: null            // what had the keys before the field for a password
    function back() { before?.forceActiveFocus(); before = null }
    Component.onDestruction: back()
    height: Math.min(list.contentHeight, most)

    PanelLists { id: lists; what: root.what }
    ListView {
        id: list
        anchors.fill: parent
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        interactive: contentHeight > height
        model: lists.rows
        delegate: Loader {
            id: row
            required property var modelData
            width: ListView.view.width
            sourceComponent: modelData.head ? head : modelData.ask ? field : entry
            Component { id: head; Head { t: root.t; c: root.c; text: row.modelData.head; more: row.modelData.note } }
            Component { id: entry; Pick { t: root.t; c: root.c; text: row.modelData.text; note: row.modelData.note; on: row.modelData.on; can: !!row.modelData.run; onClicked: row.modelData.run() } }
            Component {
                id: field
                Field {
                    c: root.c
                    hot: true
                    height: 64
                    TextInput {
                        id: word
                        anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
                        verticalAlignment: TextInput.AlignVCenter
                        clip: true
                        echoMode: TextInput.Password
                        passwordMaskDelay: 0
                        passwordCharacter: "●"
                        inputMethodHints: Qt.ImhSensitiveData | Qt.ImhHiddenText | Qt.ImhNoPredictiveText
                        color: root.c.fg
                        font { family: root.t.fonts.text; pixelSize: 28; weight: Font.Bold }
                        onAccepted: { row.modelData.ask.connectWithPsk(text); clear(); lists.asked = null; root.back() }
                        Keys.onEscapePressed: { lists.asked = null; root.back() }
                        Component.onCompleted: { root.before = root.before ?? Window.activeFocusItem; forceActiveFocus() }
                    }
                    Say { visible: !word.text; t: root.t; x: 14; anchors.verticalCenter: parent.verticalCenter; text: "password, then enter"; color: root.c.muted }
                }
            }
        }
    }
}
