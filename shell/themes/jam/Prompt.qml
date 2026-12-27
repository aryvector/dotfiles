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
    implicitWidth: 860 * unit
    implicitHeight: (slice.height + 130) * unit
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "aryshell-prompt"

    Item {
        width: 860
        height: slice.height + 130
        scale: root.unit
        transformOrigin: Item.TopLeft
        Toast {
            id: slice
            x: 20; y: 90
            width: 820; height: card.height + 118
            t: root.t; c: root.c; light: Look.light
            Paper {
                id: card
                x: 66; y: 62
                width: 688; height: words.height + 262
                c: root.c; seed: 49
                Column {
                    id: words
                    x: 36; y: 28
                    width: 616
                    spacing: 8
                    Big { t: root.t; text: root.flow?.isResponseRequired ? "a password, please" : "one moment"; color: root.c.accText; font.pixelSize: 36 }
                    Word { t: root.t; width: parent.width; text: Notifs.clean(root.flow?.message ?? "", 300); wrapMode: Text.Wrap; maximumLineCount: 4; color: root.c.fg; font.pixelSize: 22 }
                    Word { t: root.t; width: parent.width; elide: Text.ElideMiddle; text: [root.flow?.selectedIdentity?.displayName ?? "", root.flow?.actionId ?? ""].filter(s => s).join(", "); color: root.c.muted; font.pixelSize: 17 }
                }
                Rectangle {
                    id: field
                    x: 32; y: words.height + 46
                    width: 624; height: 78
                    radius: 26
                    color: root.c.field
                    border { width: 4; color: Look.light ? root.c.line : root.c.rim }
                    TextInput {
                        id: input
                        x: 28
                        width: parent.width - 56; height: parent.height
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
                        cursorDelegate: Rectangle { y: 18; width: 5; height: 42; radius: 2.5; color: root.c.accText; visible: input.activeFocus }
                        font { family: root.t.fonts.text; pixelSize: 30; letterSpacing: 6 }
                        onAccepted: {
                            if (!root.flow?.isResponseRequired) return;
                            root.flow.submit(text);
                            clear();
                        }
                        Keys.onEscapePressed: root.cancel()
                    }
                }
                Word {
                    t: root.t
                    x: 38; y: field.y + 88
                    width: 612
                    text: Notifs.clean(root.flow?.supplementaryMessage || (root.flow?.failed ? "that was not right, try again" : ""), 200)
                    color: root.c.accText
                }
                Row {
                    x: 32; y: field.y + 124
                    spacing: 14
                    Push { t: root.t; c: root.c; size: 23; on: true; text: "allow, enter"; onClicked: input.accepted() }
                    Push { t: root.t; c: root.c; size: 23; text: "no, esc"; onClicked: root.cancel() }
                }
            }
        }
        Art { t: root.t; night: !Look.light; name: root.visible ? "bun" : ""; x: 620; y: own ? 10 : 16; width: own ? 108 : 146 }
        Art { t: root.t; night: !Look.light; name: root.visible ? "berry" : ""; x: 16; y: slice.height - 20; width: 108; rotation: -8 }
    }
}
