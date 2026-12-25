import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// A program asks for the password. Above everything else, and notifications wait until it is gone. What is typed goes
// to polkit and nowhere else, and the field is emptied at once.
PanelWindow {
    id: root
    required property var t
    readonly property var k: Object.assign({}, t, { c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark })
    readonly property var c: k.c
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
    implicitWidth: 720 * unit
    implicitHeight: (frame.height + 32) * unit
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "aryshell-prompt"

    Item {
        width: 720
        height: frame.height + 32
        scale: root.unit
        transformOrigin: Item.TopLeft

        Bracket { anchors.fill: parent; ink: root.c.acc; arm: 40; thick: 4 }
        Rectangle {
            id: frame
            x: 16; y: 16
            width: 688; height: words.height + 88
            color: root.c.bg
            border { width: 1; color: root.c.edge }
            Row {
                x: 32; y: 20
                spacing: 8
                Mono { k: root.k; text: "//"; color: root.c.muted; font { pixelSize: 14; letterSpacing: 1.12 } anchors.verticalCenter: parent.verticalCenter }
                Jp { k: root.k; text: "認証"; anchors.verticalCenter: parent.verticalCenter }
                Mono { k: root.k; text: "password"; color: root.c.muted; font { pixelSize: 14; letterSpacing: 1.12 } anchors.verticalCenter: parent.verticalCenter }
            }
            Mono {
                k: root.k
                anchors { right: parent.right; rightMargin: 32 }
                y: 21
                text: "user <b>" + Notifs.clean(root.flow?.selectedIdentity?.displayName ?? "", 40).replace(/[<&]/g, "") + "</b>"
                textFormat: Text.StyledText
                color: root.c.muted
                font.pixelSize: 14
            }
            Dash { k: root.k; x: 32; y: 50; width: parent.width - 64 }

            Column {
                id: words
                x: 32; y: 66
                width: parent.width - 64
                spacing: 12

                Text {
                    width: parent.width
                    text: Notifs.clean(root.flow?.message ?? "", 300)
                    textFormat: Text.PlainText
                    wrapMode: Text.Wrap
                    maximumLineCount: 4
                    elide: Text.ElideRight
                    color: root.c.fg
                    font { family: root.k.fonts.serif; pixelSize: 20 }
                }
                Mono { k: root.k; width: parent.width; text: root.flow?.actionId ?? ""; color: root.c.muted; font.pixelSize: 14 }
                Rectangle {
                    width: parent.width
                    height: 60
                    color: root.c.card
                    border { width: 2; color: root.flow?.isResponseRequired ? root.c.acc : root.c.line }
                    TextInput {
                        id: input
                        anchors { fill: parent; leftMargin: 20; rightMargin: 20 }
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
                        cursorDelegate: Rectangle { width: 12; color: root.c.acc; visible: !input.readOnly }
                        font { family: root.k.fonts.mono; pixelSize: 20; letterSpacing: 6 }
                        onAccepted: {
                            if (!root.flow?.isResponseRequired) return;
                            root.flow.submit(text);
                            clear();
                        }
                        Keys.onEscapePressed: root.cancel()
                    }
                }
                Mono {
                    readonly property string problem: Notifs.clean(root.flow?.supplementaryMessage || (root.flow?.failed ? "that was not right, try again" : ""), 200)
                    k: root.k
                    width: parent.width
                    text: problem || "enter allows · esc cancels"
                    color: problem ? root.c.warn : root.c.muted
                }
                Row {
                    spacing: 10
                    Btn { k: root.k; text: "allow"; on: true; onClicked: input.accepted() }
                    Btn { k: root.k; text: "cancel"; onClicked: root.cancel() }
                }
            }
        }
    }
}
