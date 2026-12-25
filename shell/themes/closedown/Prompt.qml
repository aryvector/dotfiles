import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// A program asks for the password: a dialog with the sulphur mark. Above everything else, and notifications wait until it
// is gone. What is typed goes to polkit and nowhere else, and the field is emptied at once.
PanelWindow {
    id: root
    required property var t
    readonly property var c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark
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
    implicitWidth: 752 * unit
    implicitHeight: 420 * unit
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "aryshell-prompt"

    Item {
        width: 752; height: 420
        scale: root.unit
        transformOrigin: Item.TopLeft

        Rectangle { x: 32; y: 32; width: 700; height: plate.height; color: root.c.lifted }
        Rectangle {
            id: plate
            x: 20; y: 20
            width: 700; height: words.height + 32 + 56
            color: root.c.card
            border { width: 3; color: root.c.slab }
        }
        Strip { x: 20; y: 20; width: 700; t: root.t; c: root.c; light: Look.light; on: true; mark: "?"; markGround: root.t.dark.wound; markInk: "#0a0a08"; name: "password"; title: (root.flow?.selectedIdentity?.displayName ?? "") }

        Column {
            id: words
            x: 48; y: 80
            width: 644
            spacing: 12
            Mono { t: root.t; width: parent.width; text: Notifs.clean(root.flow?.message ?? "", 300); wrapMode: Text.Wrap; maximumLineCount: 4; color: root.c.fg; font { pixelSize: 18; bold: true } }
            Mono { t: root.t; width: parent.width; text: root.flow?.actionId ?? ""; color: root.c.muted; font.pixelSize: 15 }
            Rectangle {
                width: parent.width; height: 48
                color: root.c.bg
                border { width: 3; color: root.flow?.isResponseRequired ? root.c.fg : root.c.edge }
                TextInput {
                    id: input
                    anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
                    verticalAlignment: TextInput.AlignVCenter
                    clip: true
                    focus: true
                    readOnly: !root.flow?.isResponseRequired
                    // polkit decides: a one-time code may be shown, a password never is.
                    echoMode: root.flow?.responseVisible ? TextInput.Normal : TextInput.Password
                    passwordMaskDelay: 0
                    passwordCharacter: "■"
                    inputMethodHints: Qt.ImhSensitiveData | Qt.ImhHiddenText | Qt.ImhNoPredictiveText
                    color: root.c.fg
                    font { family: root.t.fonts.mono; pixelSize: 20 }
                    cursorDelegate: Rectangle { width: 4; color: root.c.accText }
                    onAccepted: {
                        if (!root.flow?.isResponseRequired) return;
                        root.flow.submit(text);
                        clear();
                    }
                    Keys.onEscapePressed: root.cancel()
                }
            }
            Mono { t: root.t; width: parent.width; height: 22; text: Notifs.clean(root.flow?.supplementaryMessage || (root.flow?.failed ? "wrong password, try again" : ""), 200) || " "; color: root.c.warn; font { pixelSize: 16; bold: true } }
            Row {
                anchors.right: parent.right
                spacing: 16
                Key { t: root.t; ink: root.c.fg; button: true; text: "esc  cancel"; onClicked: root.cancel() }
                Key { t: root.t; ink: root.c.fg; button: true; on: true; text: "enter  allow"; onClicked: input.accepted() }
            }
        }
    }
}
