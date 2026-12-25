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
    readonly property var c: s.now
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
    implicitWidth: 820 * unit
    implicitHeight: 420 * unit
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "aryshell-prompt"

    Item {
        width: 820
        height: 420
        scale: root.unit
        transformOrigin: Item.TopLeft

        Plate {
            x: 60; y: 40
            width: 700; height: words.height + 80
            t: root.s
            edge: root.c.acc
        }
        Label { x: 90; y: 20; t: root.s; text: "password"; japanese: "認証" }

        Column {
            id: words
            x: 130; y: 86
            width: 560
            spacing: 12

            Text {
                width: parent.width
                text: Notifs.clean(root.flow?.message ?? "", 300)
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                maximumLineCount: 4
                elide: Text.ElideRight
                color: root.c.fg
                font { family: root.t.fonts.mono; pixelSize: 16 }
            }
            Text {
                width: parent.width
                text: (root.flow?.selectedIdentity?.displayName ?? "") + " · " + (root.flow?.actionId ?? "")
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: root.c.muted
                font { family: root.t.fonts.mono; pixelSize: 14 }
            }
            Rectangle {
                width: parent.width
                height: 44
                color: root.c.card
                border { width: 2; color: root.flow?.isResponseRequired ? root.c.fg : root.c.line }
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
                    font { family: root.t.fonts.mono; pixelSize: 16 }
                    onAccepted: {
                        if (!root.flow?.isResponseRequired) return;
                        root.flow.submit(text);
                        clear();
                    }
                    Keys.onEscapePressed: root.cancel()
                }
            }
            Text {
                width: parent.width
                text: Notifs.clean(root.flow?.supplementaryMessage || (root.flow?.failed ? "that was not right, try again" : ""), 200) || " "
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: root.c.accText
                font { family: root.t.fonts.mono; pixelSize: 14 }
            }
            Row {
                spacing: 24
                Chip { t: root.s; key: "enter"; label: "allow"; button: true; onClicked: input.accepted() }
                Chip { t: root.s; key: "esc"; label: "cancel"; button: true; onClicked: root.cancel() }
            }
        }
    }
}
