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
        width: parent.width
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
                    height: 48
                    Big { t: root.t; x: 16; y: 14; text: row.modelData.head; color: root.c.accText; font.pixelSize: 21 }
                    Txt { t: root.t; anchors { right: parent.right; rightMargin: 16 } y: 17; text: row.modelData.note; color: root.c.muted; font.pixelSize: 18 }
                }
            }
            Component { id: entry; Entry { t: root.t; c: root.c; text: row.modelData.text; note: row.modelData.note; on: row.modelData.on; can: !!row.modelData.run; mark: root.what !== "updates" || !!row.modelData.on; onClicked: row.modelData.run() } }
            Component {
                id: field
                Item {
                    height: 60
                    Rectangle { width: parent.width; height: 52; color: root.c.ghost }
                    TextInput {
                        id: word
                        anchors { fill: parent; leftMargin: 16; rightMargin: 16; bottomMargin: 8 }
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
                    Txt { visible: !word.text; t: root.t; x: 16; y: 13; text: "password, then enter"; color: root.c.muted; font.pixelSize: 20 }
                }
            }
        }
    }
    // How loud each program is. As high as it was when it opened: nothing may move under the pointer.
    Item {
        property int high: 1
        Component.onCompleted: high = Math.max(1, Math.min(3, Audio.programs.length))
        visible: root.what === "sound"
        width: parent.width; height: visible ? 54 + 92 * high : 0
        Big { t: root.t; x: 16; y: 14; text: "programs"; color: root.c.accText; font.pixelSize: 21 }
        Txt { t: root.t; anchors { right: parent.right; rightMargin: 16 } y: 17; text: Audio.programs.length ? Audio.programs.length + (Audio.programs.length === 1 ? " plays" : " play") : "none plays"; color: root.c.muted; font.pixelSize: 18 }
        ListView {
            x: 16; y: 54; width: parent.width - 32; height: parent.height - 54
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: ScriptModel { values: root.what === "sound" ? Audio.programs : [] }
            delegate: Mixer { required property var modelData; width: ListView.view.width; t: root.t; c: root.c; node: modelData; tall: 30; app: Apps.named(modelData.properties["application.name"] || "", modelData.properties["application.id"] || "", modelData.properties["application.icon-name"] || ""); label: Notifs.clean(modelData.properties["application.name"] || Audio.name(modelData), 30).toLowerCase() }
        }
    }
}
