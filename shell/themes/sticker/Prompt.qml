import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// A program asks for the password: somebody has to sign for the parcel. Every letter is a sticker. Above everything else, and notes wait until it is gone.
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
    implicitWidth: 820 * unit
    implicitHeight: (card.height + 60) * unit
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "aryshell-prompt"

    Item {
        scale: root.unit
        transformOrigin: Item.TopLeft
        Label {
            id: card
            x: 24; y: 16
            width: 772; height: field.y + 238
            t: root.t; c: root.c
            coded: true
            title: root.flow?.isResponseRequired ? "sign for this" : "one moment"
            Column {
                id: words
                x: 30; y: 88
                width: parent.width - 60
                spacing: 6
                Txt { t: root.t; width: parent.width; text: Notifs.clean(root.flow?.message ?? "", 300); wrapMode: Text.Wrap; maximumLineCount: 4; color: root.c.fg; font.pixelSize: 24 }
                Txt { t: root.t; width: parent.width; text: "for " + (root.flow?.selectedIdentity?.displayName ?? "") + ", " + (root.flow?.actionId ?? ""); color: root.c.muted; font.pixelSize: 18 }
            }
            Rectangle {
                id: field
                x: 20; y: words.y + words.height + 22
                width: parent.width - 40; height: 96
                color: root.c.ghost
                TextInput {
                    id: input
                    x: 18
                    width: parent.width - 36; height: parent.height
                    verticalAlignment: TextInput.AlignVCenter
                    clip: true
                    focus: true
                    readOnly: !root.flow?.isResponseRequired
                    // polkit decides: a one-time code may be shown, a password never is.
                    echoMode: root.flow?.responseVisible ? TextInput.Normal : TextInput.Password
                    passwordMaskDelay: 0
                    passwordCharacter: "●"
                    inputMethodHints: Qt.ImhSensitiveData | Qt.ImhHiddenText | Qt.ImhNoPredictiveText
                    color: root.flow?.responseVisible ? root.c.fg : "transparent"
                    selectionColor: "transparent"; selectedTextColor: color
                    cursorDelegate: Rectangle { y: 22; width: 5; height: 52; color: root.c.fg; visible: input.activeFocus && !!root.flow?.responseVisible }
                    font { family: root.t.fonts.text; pixelSize: 30 }
                    onAccepted: {
                        if (!root.flow?.isResponseRequired) return;
                        root.flow.submit(text);
                        clear();
                    }
                    Keys.onEscapePressed: root.cancel()
                }
                // One for each letter, up to the edge: after that nobody can count them.
                Slaps { visible: !root.flow?.responseVisible; t: root.t; x: 14; anchors.verticalCenter: parent.verticalCenter; count: input.length; most: 8; ink: root.c.fg }
                Txt { t: root.t; visible: !input.text; x: 34; anchors.verticalCenter: parent.verticalCenter; text: "the password"; color: root.c.muted; font.pixelSize: 25 }
            }
            Txt {
                t: root.t
                x: 30; y: field.y + 106; width: parent.width - 60
                text: Notifs.clean(root.flow?.supplementaryMessage || (root.flow?.failed ? "that was not it, once more" : ""), 200)
                color: root.c.accText
                font { pixelSize: 21; weight: Font.ExtraBold }
            }
            Row {
                x: 20; y: field.y + 158
                spacing: 12
                Key { t: root.t; c: root.c; width: 410; height: 56; size: 23; on: true; text: "sign, enter"; onClicked: input.accepted() }
                Key { t: root.t; c: root.c; width: 310; height: 56; size: 23; text: "no, esc"; onClicked: root.cancel() }
            }
        }
    }
}
