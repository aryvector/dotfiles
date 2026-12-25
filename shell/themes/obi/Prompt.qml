import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// A program asks for the password. Above everything else, and slips wait until it is gone. What is typed goes to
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
    implicitWidth: 900 * unit
    implicitHeight: leaf.height * unit
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "aryshell-prompt"

    Rectangle {
        id: leaf
        width: 900
        height: 178 + words.height + 44 + 134 + 84
        scale: root.unit
        transformOrigin: Item.TopLeft
        color: root.c.card
        border { width: 2; color: root.c.rule }
        Rectangle { anchors { fill: parent; margins: 12 } color: "transparent"; border { width: 1; color: root.c.line } }

        Serif { t: root.t; x: 60; y: 56; text: "Permission"; color: root.c.fg; font { pixelSize: 60; letterSpacing: -1.2 } }
        Tate { x: 900 - 60 - 40; y: 42; size: 40; gap: 0.1; text: "認証"; color: root.c.fg }
        Rectangle { x: 60; y: 146; width: 780; height: 2; color: root.c.rule }

        Column {
            id: words
            x: 60; y: 178
            width: 780
            spacing: 12
            Serif {
                t: root.t
                width: parent.width
                topPadding: 0; bottomPadding: 0
                text: Notifs.clean(root.flow?.message ?? "", 300)
                wrapMode: Text.Wrap
                maximumLineCount: 4
                lineHeight: 34; lineHeightMode: Text.FixedHeight
                color: root.c.fg
                font.pixelSize: 26
            }
            Mono {
                t: root.t
                width: parent.width
                text: (root.flow?.selectedIdentity?.displayName ?? "") + " · " + (root.flow?.actionId ?? "")
                color: root.c.muted
                font.pixelSize: 16
            }
        }

        // The band, as on the lock screen: the password is written on it.
        Rectangle {
            id: field
            y: words.y + words.height + 32
            width: 900; height: 134
            color: root.t.dark.obi
            Mono { t: root.t; x: 60; y: 18; text: "// " + (root.flow?.isResponseRequired ? "type to allow" : "checking"); color: root.t.dark.onObi; font { pixelSize: 16; letterSpacing: 1.3 } }
            Mono {
                t: root.t
                anchors { right: parent.right; rightMargin: 60 }
                y: 18
                width: 500
                horizontalAlignment: Text.AlignRight
                text: Notifs.clean(root.flow?.supplementaryMessage || (root.flow?.failed ? "that was not right, try again" : ""), 200)
                color: root.t.dark.onObi
                font { pixelSize: 16; bold: true }
            }
            TextInput {
                id: input
                x: 60; y: 50
                width: 780; height: 54
                verticalAlignment: TextInput.AlignVCenter
                clip: true
                focus: true
                readOnly: !root.flow?.isResponseRequired
                // polkit decides: a one-time code may be shown, a password never is.
                echoMode: root.flow?.responseVisible ? TextInput.Normal : TextInput.Password
                passwordMaskDelay: 0
                passwordCharacter: "●"
                inputMethodHints: Qt.ImhSensitiveData | Qt.ImhHiddenText | Qt.ImhNoPredictiveText
                color: root.t.dark.onObi
                cursorDelegate: Rectangle { width: 3; color: root.t.dark.onObi; visible: input.activeFocus }
                font { family: root.t.fonts.mono; pixelSize: 26; letterSpacing: 8 }
                onAccepted: {
                    if (!root.flow?.isResponseRequired) return;
                    root.flow.submit(text);
                    clear();
                }
                Keys.onEscapePressed: root.cancel()
            }
            Rectangle { x: 60; y: 106; width: 780; height: 2; color: root.t.dark.onObi }
        }
        Row {
            x: 60
            anchors { top: field.bottom; topMargin: 30 }
            spacing: 28
            Key { t: root.t; ink: root.c.fg; faint: root.c.muted; back: root.c.card; key: "enter"; label: "allow"; button: true; onClicked: input.accepted() }
            Key { t: root.t; ink: root.c.fg; faint: root.c.muted; back: root.c.card; key: "esc"; label: "cancel"; button: true; onClicked: root.cancel() }
        }
    }
}
