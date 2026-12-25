import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// A program asks for the password: a piece of the wound laid on top. Above everything else, and notifications wait until
// it is gone. What is typed goes to polkit and nowhere else, and the field is emptied at once.
PanelWindow {
    id: root
    required property var t
    readonly property bool light: Look.light
    readonly property var c: light ? Object.assign({}, t.dark, t.light) : t.dark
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
    implicitWidth: 900 * unit
    implicitHeight: 560 * unit
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "aryshell-prompt"

    component Burnt: Dot { t: root.t; color: root.c.ink; cast: root.light ? 0 : 3 }

    Item {
        width: 900; height: 560
        scale: root.unit
        transformOrigin: Item.TopLeft

        Rectangle { x: 52; y: 52; width: 812; height: plate.height; color: root.light ? root.c.cut : "#000000" }
        Rectangle { x: 30; y: 30; width: 812; height: plate.height; color: root.c.hot }
        Rectangle { id: plate; x: 8; y: 8; width: 812; height: words.y + words.height + 26 - y; color: root.c.plate }
        Rectangle { x: 14; y: 14; width: 800; height: plate.height - 12; color: root.c.void }
        Slab { t: root.t; c: root.c; x: 14; y: 14; width: 800; height: 64 }
        Rip { t: root.t; dark: root.light; x: 14; y: 74; width: 800; from: 900; row: 3 }
        Dot { t: root.t; x: 34; y: 14; height: 60; text: "the password"; color: root.c.onTape; font.pixelSize: 48 }
        Dot { t: root.t; x: 420; y: 14; width: 374; height: 60; horizontalAlignment: Text.AlignRight; text: root.flow?.selectedIdentity?.displayName ?? ""; color: root.c.grey }

        Column {
            id: words
            x: 34; y: 94
            width: 760
            spacing: 14
            Burnt { width: parent.width; text: Notifs.clean(root.flow?.message ?? "", 300); wrapMode: Text.Wrap; maximumLineCount: 4; lineHeight: 40; lineHeightMode: Text.FixedHeight; font.pixelSize: 32 }
            Burnt { width: parent.width; text: root.flow?.actionId ?? ""; color: root.c.dim; font.pixelSize: 22 }
            Rectangle {
                width: parent.width; height: 76
                color: root.c.tape
                border { width: 4; color: root.flow?.isResponseRequired ? root.c.plate : root.c.rim }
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
                    color: root.c.onTape
                    font { family: root.t.fonts.display; pixelSize: 32; letterSpacing: 6 }
                    cursorDelegate: Rectangle { width: 6; color: root.c.acid }
                    onAccepted: {
                        if (!root.flow?.isResponseRequired) return;
                        root.flow.submit(text);
                        clear();
                    }
                    Keys.onEscapePressed: root.cancel()
                }
            }
            Burnt { width: parent.width; height: 32; text: Notifs.clean(root.flow?.supplementaryMessage || (root.flow?.failed ? "wrong password, try again" : ""), 200) || " " }
            Row {
                anchors.right: parent.right
                spacing: 18
                Key { t: root.t; ink: root.c.ink; back: root.c.void; button: true; text: "esc  cancel"; onClicked: root.cancel() }
                Key { t: root.t; ink: root.c.ink; back: root.c.void; button: true; on: true; text: "enter  allow"; onClicked: input.accepted() }
            }
        }
    }
}
