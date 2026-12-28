import QtQuick
import qs.services

// What is behind a switch: the networks, the devices, where the sound goes, the updates. services/PanelLists.qml knows them.
Field {
    id: root
    required property var t
    property string what
    property real most: 900
    property var before: null            // what had the keys before the field for a password
    function back() { before?.forceActiveFocus(); before = null }
    Component.onDestruction: back()
    height: Math.min(list.contentHeight, most) + 24

    PanelLists { id: lists; what: root.what }
    ListView {
        id: list
        x: 10; y: 8
        width: root.inner.width - 20; height: root.inner.height - 16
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
            Component { id: entry; Choose { t: root.t; c: root.c; text: row.modelData.text; note: row.modelData.note; on: row.modelData.on; can: !!row.modelData.run; onClicked: row.modelData.run() } }
            Component {
                id: field
                Item {
                    height: 64
                    Rectangle { y: 4; width: parent.width; height: 54; color: root.c.card; border { width: 2; color: root.c.hot } }
                    TextInput {
                        id: word
                        anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
                        verticalAlignment: TextInput.AlignVCenter
                        clip: true
                        echoMode: TextInput.Password
                        passwordMaskDelay: 0
                        passwordCharacter: "*"
                        inputMethodHints: Qt.ImhSensitiveData | Qt.ImhHiddenText | Qt.ImhNoPredictiveText
                        color: root.c.fg
                        renderType: Text.NativeRendering
                        font { family: root.t.fonts.mono; pixelSize: 32; hintingPreference: Font.PreferNoHinting }
                        onAccepted: { row.modelData.ask.connectWithPsk(text); clear(); lists.asked = null; root.back() }
                        Keys.onEscapePressed: { lists.asked = null; root.back() }
                        Component.onCompleted: { root.before = root.before ?? Window.activeFocusItem; forceActiveFocus() }
                    }
                    Mono { visible: !word.text; t: root.t; x: 14; anchors.verticalCenter: parent.verticalCenter; text: "password, then enter"; color: root.c.muted }
                }
            }
        }
    }
}
