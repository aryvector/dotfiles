import QtQuick
import Quickshell
import qs.services

// What stands behind a switch: the networks, the devices, where the sound goes, the updates. services/PanelLists.qml knows them.
Column {
    id: root
    required property var t
    required property var c
    property string what
    property real most: 900
    property var before: null            // what had the keys before the field for a password
    function back() { before?.forceActiveFocus(); before = null }
    Component.onDestruction: back()

    PanelLists { id: lists; what: root.what }
    ListView {
        x: 14; width: parent.width - 28
        height: Math.min(contentHeight, root.most)
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        interactive: contentHeight > height
        model: lists.rows
        delegate: Loader {
            id: row
            required property var modelData
            width: ListView.view.width
            sourceComponent: modelData.head ? head : modelData.ask ? field : entry
            Component {
                id: head
                Item {
                    height: 54
                    Big { t: root.t; y: 14; text: row.modelData.head; color: root.c.fg; font.pixelSize: 25 }
                    Txt { t: root.t; anchors.right: parent.right; y: 18; text: row.modelData.note; color: root.c.muted; font.pixelSize: 19 }
                }
            }
            Component { id: entry; Entry { t: root.t; c: root.c; text: row.modelData.text; note: row.modelData.note; on: row.modelData.on; can: !!row.modelData.run; mark: root.what !== "updates"; onClicked: row.modelData.run() } }
            Component {
                id: field
                Item {
                    height: 60
                    Rectangle { width: parent.width; height: 52; radius: 26; color: root.c.field; border { width: 4; color: root.c.line } }
                    TextInput {
                        id: word
                        anchors { fill: parent; leftMargin: 26; rightMargin: 26; bottomMargin: 8 }
                        verticalAlignment: TextInput.AlignVCenter
                        clip: true
                        echoMode: TextInput.Password
                        passwordMaskDelay: 0
                        passwordCharacter: "●"
                        inputMethodHints: Qt.ImhSensitiveData | Qt.ImhHiddenText | Qt.ImhNoPredictiveText
                        color: root.c.fg
                        font { family: root.t.fonts.text; pixelSize: 21 }
                        onAccepted: { row.modelData.ask.connectWithPsk(text); clear(); lists.asked = null; root.back() }
                        Keys.onEscapePressed: { lists.asked = null; root.back() }
                        Component.onCompleted: { root.before = root.before ?? Window.activeFocusItem; forceActiveFocus() }
                    }
                    Txt { visible: !word.text; t: root.t; x: 26; y: 13; text: "password, then enter"; color: root.c.muted; font.pixelSize: 20 }
                }
            }
        }
    }
    // How loud each program is. Three high whatever plays: nothing may move under the pointer.
    Item {
        visible: root.what === "sound"
        width: parent.width; height: visible ? 270 : 0
        Big { t: root.t; x: 14; y: 14; text: "programs"; color: root.c.fg; font.pixelSize: 25 }
        Txt { t: root.t; anchors { right: parent.right; rightMargin: 14 } y: 18; text: Audio.programs.length ? "" : "none plays"; color: root.c.muted; font.pixelSize: 19 }
        ListView {
            x: 14; y: 54; width: parent.width - 28; height: 210
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: ScriptModel { values: root.what === "sound" ? Audio.programs : [] }
            delegate: Mixer { required property var modelData; width: ListView.view.width; t: root.t; c: root.c; node: modelData; sign: "note"; label: Notifs.clean(modelData.properties["application.name"] || Audio.name(modelData), 30).toLowerCase() }
        }
    }
}
