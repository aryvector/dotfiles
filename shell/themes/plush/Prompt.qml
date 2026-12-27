import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// A program asks for the password: the whale brings a pink cushion. Above everything else, and notes wait until it is gone.
// What is typed goes to polkit and nowhere else, and the field is emptied at once.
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
    implicitWidth: 900 * unit
    implicitHeight: (card.height + 100) * unit
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "aryshell-prompt"

    Item {
        width: 900; height: card.height + 100
        scale: root.unit
        transformOrigin: Item.TopLeft
        Cushion {
            id: card
            y: 80
            width: 900; height: field.y + 238
            c: root.c
            pink: true
            Column {
                id: words
                x: 60; y: 52
                width: 780
                spacing: 8
                Big { t: root.t; text: root.flow?.isResponseRequired ? "may it?" : "one moment"; color: root.c.fg; font.pixelSize: 56 }
                Txt { t: root.t; width: parent.width; text: Notifs.clean(root.flow?.message ?? "", 300); wrapMode: Text.Wrap; maximumLineCount: 4; color: root.c.fg; font.pixelSize: 25 }
                Txt { t: root.t; width: parent.width; text: "for " + (root.flow?.selectedIdentity?.displayName ?? "") + " · " + (root.flow?.actionId ?? ""); color: root.c.fg; font.pixelSize: 19 }
            }
            Rectangle {
                id: field
                x: 56; y: words.y + words.height + 26
                width: 788; height: 80; radius: 40
                color: root.c.field
                border { width: 6; color: root.c.line }
                Sign { x: 26; y: 23; size: 34; weight: 3; name: "lock"; color: root.c.fg }
                TextInput {
                    id: input
                    x: 78
                    width: parent.width - x - 34; height: parent.height
                    verticalAlignment: TextInput.AlignVCenter
                    clip: true
                    focus: true
                    readOnly: !root.flow?.isResponseRequired
                    // polkit decides: a one-time code may be shown, a password never is.
                    echoMode: root.flow?.responseVisible ? TextInput.Normal : TextInput.Password
                    passwordMaskDelay: 0
                    passwordCharacter: "●"
                    inputMethodHints: Qt.ImhSensitiveData | Qt.ImhHiddenText | Qt.ImhNoPredictiveText
                    color: root.c.fg
                    cursorDelegate: Rectangle { y: 20; width: 4; height: 40; radius: 2; color: root.c.accText; visible: input.activeFocus }
                    font { family: root.t.fonts.text; pixelSize: 28; letterSpacing: 6 }
                    onAccepted: {
                        if (!root.flow?.isResponseRequired) return;
                        root.flow.submit(text);
                        clear();
                    }
                    Keys.onEscapePressed: root.cancel()
                }
                Txt { t: root.t; visible: !input.text; x: 86; anchors.verticalCenter: parent.verticalCenter; text: "the password"; color: root.c.muted; font.pixelSize: 25 }
            }
            Txt {
                t: root.t
                x: 64; y: field.y + 90; width: 772
                text: Notifs.clean(root.flow?.supplementaryMessage || (root.flow?.failed ? "that was not right, once more" : ""), 200)
                color: root.c.fg
                font { pixelSize: 21; weight: Font.DemiBold }
            }
            Row {
                x: 60; y: field.y + 130
                spacing: 16
                Pill { t: root.t; c: root.c; height: 54; size: 23; on: true; text: "yes · enter"; onClicked: input.accepted() }
                Pill { t: root.t; c: root.c; height: 54; size: 23; text: "no · esc"; onClicked: root.cancel() }
            }
        }
        Sewn { t: root.t; light: Look.light; name: "whale"; x: 690; y: 0; width: 168; height: 162 }
    }
}
