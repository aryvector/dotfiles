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
    implicitWidth: 900 * unit
    implicitHeight: 600 * unit
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "aryshell-prompt"

    Item {
        width: 900
        height: 600
        scale: root.unit
        transformOrigin: Item.TopLeft

        Rectangle { x: 36; y: 172; width: 844; height: panel.height; color: root.s.acc }
        Rectangle {
            id: panel
            x: 20; y: 156
            width: 844; height: words.height + 112
            color: root.s.bg
            border { width: 5; color: root.s.fg }
            Tag { s: root.s; spot: true; text: "password · " + (root.flow?.selectedIdentity?.displayName ?? "") }

            Column {
                id: words
                x: 40; y: 84
                width: parent.width - 80
                spacing: 16
                Rectangle {
                    width: parent.width
                    height: 76
                    color: root.s.bg
                    border { width: 4; color: root.flow?.isResponseRequired ? root.s.fg : root.s.muted }
                    TextInput {
                        id: input
                        anchors { fill: parent; leftMargin: 24; rightMargin: 24 }
                        verticalAlignment: TextInput.AlignVCenter
                        clip: true
                        focus: true
                        readOnly: !root.flow?.isResponseRequired
                        // polkit decides: a one-time code may be shown, a password never is.
                        echoMode: root.flow?.responseVisible ? TextInput.Normal : TextInput.Password
                        passwordMaskDelay: 0
                        passwordCharacter: "●"
                        inputMethodHints: Qt.ImhSensitiveData | Qt.ImhHiddenText | Qt.ImhNoPredictiveText
                        color: root.s.fg
                        font { family: root.s.mono; pixelSize: 30; letterSpacing: 6 }
                        cursorDelegate: Rectangle { width: 6; color: root.s.accText; visible: input.cursorVisible }
                        onAccepted: {
                            if (!root.flow?.isResponseRequired) return;
                            root.flow.submit(text);
                            clear();
                        }
                        Keys.onEscapePressed: root.cancel()
                    }
                }
                Mono {
                    width: parent.width
                    s: root.s
                    color: said ? root.s.accText : root.s.muted
                    font { pixelSize: 16; bold: !!said }
                    readonly property string said: Notifs.clean(root.flow?.supplementaryMessage || (root.flow?.failed ? "that was not right, try again" : ""), 200)
                    text: said || (root.flow?.actionId ?? "")
                }
                Row {
                    spacing: 14
                    Key { s: root.s; size: 20; text: "allow ↵"; on: true; button: true; onClicked: input.accepted() }
                    Key { s: root.s; size: 20; text: "cancel · esc"; button: true; onClicked: root.cancel() }
                }
            }
        }
        // The program speaks.
        Balloon {
            x: 60; y: 6
            width: 760; height: 146
            s: root.s
            round: 2.6
            tip: Qt.point(340, 206)
            Column {
                anchors.centerIn: parent
                width: 600
                Mono { width: parent.width; horizontalAlignment: Text.AlignHCenter; s: root.s; color: root.s.black; font { pixelSize: 16; bold: true; letterSpacing: 0.96 } text: "// a program asks" }
                Serif {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    s: root.s
                    color: root.s.black
                    font.pixelSize: 24
                    wrapMode: Text.Wrap
                    maximumLineCount: 3
                    text: Notifs.clean(root.flow?.message ?? "", 300)
                }
            }
        }
    }
}
