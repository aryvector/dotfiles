import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// A program asks for the password: one koma in the middle of the screen, and the word goes on the red line. Above
// everything else, and notifications wait until it is gone. What is typed goes to polkit and nowhere else, and the field
// is emptied at once.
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
    implicitWidth: 820 * unit
    implicitHeight: 460 * unit
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "aryshell-prompt"

    Item {
        width: 820; height: 460
        scale: root.unit
        transformOrigin: Item.TopLeft

        Item {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 20
            width: 700; height: words.height + 76
            Rectangle { x: 14; y: 14; width: parent.width; height: parent.height; color: "#000000"; border { width: 1; color: root.c.line } }
            Comb { x: parent.width; width: 30; height: parent.height; ink: root.c.acc }
            Rectangle { anchors.fill: parent; color: root.c.bg; border { width: 4; color: root.c.fg } }

            Column {
                id: words
                x: 44; y: 36
                width: parent.width - 88

                Item {
                    width: parent.width; height: 40
                    Mono { t: root.t; width: parent.width - 180; text: (root.flow?.selectedIdentity?.displayName ?? "") || Quickshell.env("USER"); color: root.c.fg; font { pixelSize: 26; bold: true } }
                    Row {
                        anchors { right: parent.right; top: parent.top; topMargin: 8 }
                        spacing: 10
                        Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 10; height: 10; color: root.c.acc }
                        Mono { t: root.t; text: "hold"; color: root.c.fg }
                        Kana { text: "認証"; color: root.c.muted }
                    }
                }
                Serif {
                    t: root.t
                    width: parent.width
                    topPadding: 8
                    text: Notifs.clean(root.flow?.message ?? "", 300)
                    wrapMode: Text.Wrap
                    maximumLineCount: 4
                    lineHeight: 1.25
                    color: root.c.fg
                    font.pixelSize: 22
                }
                Mono { t: root.t; width: parent.width; topPadding: 8; text: root.flow?.actionId ?? ""; color: root.c.muted; font.pixelSize: 15 }
                Item {
                    width: parent.width; height: 74
                    TextInput {
                        id: input
                        anchors { left: parent.left; right: parent.right; bottom: line.top; bottomMargin: 8 }
                        height: 36
                        verticalAlignment: TextInput.AlignVCenter
                        clip: true
                        focus: true
                        readOnly: !root.flow?.isResponseRequired
                        // polkit decides: a one-time code may be shown, a password never is.
                        echoMode: root.flow?.responseVisible ? TextInput.Normal : TextInput.Password
                        passwordMaskDelay: 0
                        passwordCharacter: "▌"
                        inputMethodHints: Qt.ImhSensitiveData | Qt.ImhHiddenText | Qt.ImhNoPredictiveText
                        color: root.c.fg
                        cursorDelegate: Item { Rectangle { visible: root.flow?.isResponseRequired ?? false; y: 28; width: 18; height: 5; color: root.c.cursor } }
                        font { family: root.t.fonts.mono; pixelSize: 26 }
                        onAccepted: {
                            if (!root.flow?.isResponseRequired) return;
                            root.flow.submit(text);
                            clear();
                        }
                        Keys.onEscapePressed: root.cancel()
                    }
                    Rectangle { id: line; anchors.bottom: parent.bottom; width: parent.width; height: 4; color: root.flow?.isResponseRequired ? root.c.acc : root.c.line }
                }
                Serif {
                    t: root.t
                    width: parent.width
                    topPadding: 14; bottomPadding: 14
                    text: Notifs.clean(root.flow?.supplementaryMessage || (root.flow?.failed ? "wrong password, try again" : ""), 200) || "type your password, then press enter."
                    color: root.c.fg
                }
                Row {
                    spacing: 24
                    Key { t: root.t; c: root.c; keys: ["enter"]; label: "allow"; button: true; onClicked: input.accepted() }
                    Key { t: root.t; c: root.c; keys: ["esc"]; label: "cancel"; button: true; onClicked: root.cancel() }
                }
            }
        }
    }
}
