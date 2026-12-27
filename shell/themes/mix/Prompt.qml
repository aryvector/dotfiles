import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// A program asks for the password: a small window in the middle of the screen, and she asks what it is for. Above everything else,
// and notifications wait until it is gone. What is typed goes to polkit and nowhere else, and the field
// is emptied at once.
PanelWindow {
    id: root
    required property var t
    readonly property var c: Object.assign({}, t.dark, Look.light ? t.light : {})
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
    implicitWidth: 880 * unit
    implicitHeight: 560 * unit
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "aryshell-prompt"

    Item {
        width: 880; height: 560
        scale: root.unit
        transformOrigin: Item.TopLeft

        Win {
            t: root.t; c: root.c
            active: true
            x: 60; y: 50
            width: 760; height: words.height + 38 + 60
            title: "password"; sub: "only for you and me"
            icon: "lock"
            Column {
                id: words
                x: 36; y: 28
                width: 684
                Hand { width: parent.width; text: (root.flow?.selectedIdentity?.displayName ?? "") || Quickshell.env("USER"); color: root.c.fg }
                Mono { t: root.t; width: parent.width; topPadding: 10; text: Notifs.clean(root.flow?.message ?? "", 300); wrapMode: Text.Wrap; maximumLineCount: 4; color: root.c.fg }
                Mono { t: root.t; width: parent.width; topPadding: 8; text: root.flow?.actionId ?? ""; color: root.c.muted }
                Item {
                    width: parent.width; height: 74
                    Rectangle { y: 18; width: parent.width; height: 52; color: root.c.ink; border { width: 2; color: root.flow?.isResponseRequired ? root.c.lit : root.c.line } }
                    TextInput {
                        id: input
                        x: 16; y: 18
                        width: parent.width - 32; height: 52
                        verticalAlignment: TextInput.AlignVCenter
                        clip: true
                        focus: true
                        readOnly: !root.flow?.isResponseRequired
                        // polkit decides: a one-time code may be shown, a password never is.
                        echoMode: root.flow?.responseVisible ? TextInput.Normal : TextInput.Password
                        passwordMaskDelay: 0
                        passwordCharacter: "\u2665"
                        inputMethodHints: Qt.ImhSensitiveData | Qt.ImhHiddenText | Qt.ImhNoPredictiveText
                        color: root.c.fg
                        cursorDelegate: Item { Rectangle { visible: root.flow?.isResponseRequired ?? false; x: 2; y: 4; width: 14; height: input.height - 26 } }
                        renderType: Text.NativeRendering
                        font { family: root.t.fonts.mono; pixelSize: 22; hintingPreference: Font.PreferNoHinting }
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
                    width: parent.width
                    wrapMode: Text.Wrap; maximumLineCount: 3
                    topPadding: 14; bottomPadding: 18
                    text: Notifs.clean(root.flow?.supplementaryMessage || (root.flow?.failed ? "that was not it. try again?" : ""), 200) || "type your password, then press enter."
                    color: root.c.muted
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
