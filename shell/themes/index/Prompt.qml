import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services
import "skin.js" as Skin

// A program asks for the password. Above everything else, and notifications wait until it is gone. What is typed goes
// to polkit and nowhere else, and the field is emptied at once.
PanelWindow {
    id: root
    required property var t
    readonly property var s: Skin.of(t, Look.light)
    readonly property var flow: Auth.flow
    readonly property real unit: (screen?.height ?? 1440) / 1440

    onFlowChanged: {
        input.clear();
        if (flow) screen = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0];
    }
    function cancel() {
        input.clear();
        flow?.cancelAuthenticationRequest();
    }

    visible: !!flow
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    implicitWidth: 860 * unit
    implicitHeight: 480 * unit
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "aryshell-prompt"

    Item {
        width: 860
        height: 480
        scale: root.unit
        transformOrigin: Item.TopLeft

        Frame {
            x: 10; y: 10
            width: 840; height: words.height + 42 + 60
            s: root.s
            crumbs: ["a program asks", "password"]
            Column {
                id: words
                x: 30; y: 30
                width: parent.width - 60
                Serif { width: parent.width; s: root.s; font.pixelSize: 27; wrapMode: Text.Wrap; maximumLineCount: 3; text: Notifs.clean(root.flow?.message ?? "", 300) }
                Item { width: 1; height: 26 }
                Section { width: parent.width; s: root.s; title: "password"; count: root.flow?.selectedIdentity?.displayName ?? "" }
                Item { width: 1; height: 16 }
                Rectangle {
                    width: parent.width
                    height: 72
                    color: root.s.bg
                    border { width: 1; color: root.flow?.isResponseRequired ? root.s.acc : root.s.muted }
                    TextInput {
                        id: input
                        anchors { fill: parent; leftMargin: 22; rightMargin: 22 }
                        verticalAlignment: TextInput.AlignVCenter
                        clip: true
                        focus: true
                        readOnly: !root.flow?.isResponseRequired
                        // polkit decides: a one-time code may be shown, a password never is.
                        echoMode: root.flow?.responseVisible ? TextInput.Normal : TextInput.Password
                        passwordMaskDelay: 0
                        passwordCharacter: "•"
                        inputMethodHints: Qt.ImhSensitiveData | Qt.ImhHiddenText | Qt.ImhNoPredictiveText
                        color: root.s.fg
                        font { family: root.s.mono; pixelSize: 30; letterSpacing: 9 }
                        cursorDelegate: Item { width: 18; visible: input.cursorVisible; Rectangle { anchors { bottom: parent.bottom; bottomMargin: 4 } width: 18; height: 3; color: root.s.accText } }
                        onAccepted: {
                            if (!root.flow?.isResponseRequired) return;
                            root.flow.submit(text);
                            clear();
                        }
                        Keys.onEscapePressed: root.cancel()
                    }
                }
                Item { width: 1; height: 16 }
                Item {
                    width: parent.width; height: 32
                    Mono {
                        width: parent.width - answers.width - 20
                        height: 32
                        verticalAlignment: Text.AlignVCenter
                        s: root.s
                        readonly property string said: Notifs.clean(root.flow?.supplementaryMessage || (root.flow?.failed ? "that was not right, try again" : ""), 200)
                        color: said ? root.s.accText : root.s.muted
                        font.pixelSize: 16
                        text: said || (root.flow?.actionId ?? "")
                    }
                    Row {
                        id: answers
                        anchors.right: parent.right
                        spacing: 10
                        Pill { s: root.s; text: "enter → allow"; on: true; onClicked: input.accepted() }
                        Pill { s: root.s; text: "esc → cancel"; onClicked: root.cancel() }
                    }
                }
            }
        }
    }
}
