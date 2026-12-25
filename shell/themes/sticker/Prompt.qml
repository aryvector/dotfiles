import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// A program asks for the password. Above everything else, and notes wait until it is gone. What is typed goes to
// polkit and nowhere else, and the field is emptied at once.
PanelWindow {
    id: root
    required property var t
    readonly property var c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property var flow: Auth.flow
    readonly property real unit: Math.min((screen?.height ?? 1440) / 1440, (screen?.width ?? 2560) / 2000)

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
    implicitWidth: 788 * unit
    implicitHeight: (card.height + 112) * unit
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "aryshell-prompt"

    Item {
        width: 788
        height: card.height + 112
        scale: root.unit
        transformOrigin: Item.TopLeft
        Card {
            id: card
            y: 102
            width: 780; height: words.height + 300
            t: root.t; c: root.c
            shadow: root.t.dark.acc
            head: root.flow?.isResponseRequired ? "a program asks" : "checking"
            fact: "polkit"
            Column {
                id: words
                x: 6
                width: 720
                spacing: 8
                Mono { t: root.t; text: "and the password is?"; color: root.c.fg; font { pixelSize: 26; bold: true } }
                Serif {
                    t: root.t
                    width: parent.width
                    text: Notifs.clean(root.flow?.message ?? "", 300)
                    wrapMode: Text.Wrap
                    maximumLineCount: 4
                    color: root.c.fg
                    font.pixelSize: 20
                }
                Mono { t: root.t; width: parent.width; text: (root.flow?.selectedIdentity?.displayName ?? "") + " · " + (root.flow?.actionId ?? ""); color: root.c.muted; font.pixelSize: 14 }
            }
            Rectangle {
                id: field
                x: 6; y: words.height + 26
                width: 720; height: 88
                radius: 44
                color: root.c.bg
                border { width: 4; color: root.c.edge }
                TextInput {
                    id: input
                    x: 36
                    width: parent.width - 72; height: parent.height
                    verticalAlignment: TextInput.AlignVCenter
                    clip: true
                    focus: true
                    readOnly: !root.flow?.isResponseRequired
                    // polkit decides: a one-time code may be shown, a password never is.
                    echoMode: root.flow?.responseVisible ? TextInput.Normal : TextInput.Password
                    passwordMaskDelay: 0
                    passwordCharacter: "●"
                    inputMethodHints: Qt.ImhSensitiveData | Qt.ImhHiddenText | Qt.ImhNoPredictiveText
                    color: root.c.accText
                    cursorDelegate: Rectangle { y: 22; width: 6; height: 44; radius: 3; color: root.c.edge; visible: input.activeFocus }
                    font { family: root.t.fonts.mono; pixelSize: 28; letterSpacing: 8 }
                    onAccepted: {
                        if (!root.flow?.isResponseRequired) return;
                        root.flow.submit(text);
                        clear();
                    }
                    Keys.onEscapePressed: root.cancel()
                }
            }
            Mono {
                t: root.t
                x: 12; y: field.y + 100
                width: 700
                text: Notifs.clean(root.flow?.supplementaryMessage || (root.flow?.failed ? "that was not right, try again" : ""), 200)
                color: root.c.pinkText
                font { pixelSize: 15; bold: true }
            }
            Row {
                x: 9; y: field.y + 136
                spacing: 16
                Pill { t: root.t; c: root.c; height: 44; size: 15; text: "enter · allow"; on: true; button: true; onClicked: input.accepted() }
                Pill { t: root.t; c: root.c; height: 44; size: 15; text: "esc · cancel"; button: true; onClicked: root.cancel() }
            }
        }
        Tape { x: 96; y: 84; width: 150; rotation: -3; color: root.t.dark.pink }
        Blink { t: root.t; light: Look.light; x: 620; y: 3; width: 116; mood: root.flow?.failed && !input.text ? "sad" : input.text ? "alert" : "look" }
    }
}
