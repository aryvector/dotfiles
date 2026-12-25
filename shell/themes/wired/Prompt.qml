import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// A program asks for the password: a terminal that waits for one word. Above everything else, and messages wait until it
// is gone. What is typed goes to polkit and nowhere else, and the field is emptied at once.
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
            width: 720; height: words.height
            Rectangle { x: 12; y: 12; width: parent.width; height: parent.height; color: root.c.dim }
            Rectangle { anchors.fill: parent; color: root.c.bg; border { width: 2; color: root.c.tone } }

            Column {
                id: words
                x: 28
                width: parent.width - 56

                Head { t: root.t; c: root.c; width: parent.width; text: "permission"; more: (root.flow?.selectedIdentity?.displayName ?? "") || Quickshell.env("USER") }
                Mono {
                    t: root.t
                    width: parent.width
                    topPadding: 18
                    text: Notifs.clean(root.flow?.message ?? "", 300)
                    wrapMode: Text.Wrap
                    maximumLineCount: 4
                    lineHeight: 1.25
                    color: root.c.fg
                    font.pixelSize: 18
                }
                Mono { t: root.t; width: parent.width; topPadding: 6; bottomPadding: 20; text: root.flow?.actionId ?? ""; color: root.c.muted; font.pixelSize: 14 }
                Rectangle {
                    width: parent.width; height: 72
                    color: root.c.bg
                    border { width: 1; color: root.flow?.isResponseRequired ? root.c.tone : root.c.line }
                    Dot { id: ask; t: root.t; x: 20; anchors.verticalCenter: parent.verticalCenter; text: "password >"; color: root.c.acc; font.pixelSize: 32 }
                    TextInput {
                        id: input
                        anchors { left: ask.right; leftMargin: 14; right: parent.right; rightMargin: 20; verticalCenter: parent.verticalCenter }
                        height: 40
                        verticalAlignment: TextInput.AlignVCenter
                        clip: true
                        focus: true
                        readOnly: !root.flow?.isResponseRequired
                        // polkit decides: a one-time code may be shown, a password never is.
                        echoMode: root.flow?.responseVisible ? TextInput.Normal : TextInput.Password
                        passwordMaskDelay: 0
                        passwordCharacter: "•"
                        inputMethodHints: Qt.ImhSensitiveData | Qt.ImhHiddenText | Qt.ImhNoPredictiveText
                        color: root.c.fg
                        cursorDelegate: Item { Rectangle { visible: root.flow?.isResponseRequired ?? false; x: 4; y: 9; width: 16; height: 32; color: root.c.tone } }
                        font { family: root.t.fonts.display; pixelSize: 32 }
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
                    topPadding: 14; bottomPadding: 14
                    text: Notifs.clean(root.flow?.supplementaryMessage || (root.flow?.failed ? "wrong password, try again." : ""), 200) || "type your password, then press enter."
                    color: root.flow?.failed ? root.c.fg : root.c.muted
                    font.pixelSize: 14
                }
                Row {
                    spacing: 24
                    bottomPadding: 24
                    Key { t: root.t; c: root.c; keys: ["enter"]; label: "allow"; lit: true; button: true; onClicked: input.accepted() }
                    Key { t: root.t; c: root.c; keys: ["esc"]; label: "cancel"; button: true; onClicked: root.cancel() }
                }
            }
        }
    }
}
