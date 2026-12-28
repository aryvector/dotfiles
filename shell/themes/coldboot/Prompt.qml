import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// A program asks for the password: a window in the middle of the screen. Above everything else, and notifications wait until it
// is gone. What is typed goes to polkit and nowhere else, and the field is emptied at once.
PanelWindow {
    id: root
    required property var t
    readonly property var c: Object.assign({}, t.dark, Look.light ? t.light : {})
    readonly property var flow: Auth.flow
    readonly property bool asks: flow?.isResponseRequired ?? false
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
    implicitWidth: 840 * unit
    implicitHeight: 640 * unit
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "aryshell-prompt"

    Item {
        width: 840; height: 640
        scale: root.unit
        transformOrigin: Item.TopLeft

        Win {
            t: root.t; c: root.c
            active: true
            x: 16; y: Math.round((640 - height) / 2)
            width: 800; height: words.height + 60 + 100
            title: "Password"
            buttons: [["close", root.cancel]]
            Art { x: 24; y: 24; name: "lock" }
            Column {
                id: words
                x: 124; y: 20
                width: 630
                Mono { t: root.t; bold: true; width: parent.width; text: "Password for " + ((root.flow?.selectedIdentity?.displayName ?? "") || Quickshell.env("USER")); color: root.c.fg }
                Mono { t: root.t; width: parent.width; text: Notifs.clean(root.flow?.message ?? "", 300); wrapMode: Text.Wrap; maximumLineCount: 4; lineHeight: 38; lineHeightMode: Text.FixedHeight; color: root.c.fg }
                Mono { t: root.t; size: 16; topPadding: 4; width: parent.width; text: root.flow?.actionId ?? ""; color: root.c.muted }
                Item {
                    width: parent.width; height: 84
                    Field {
                        c: root.c
                        y: 14; width: parent.width; height: 56
                        TextInput {
                            id: input
                            x: 12
                            width: parent.width - 24; height: 48
                            verticalAlignment: TextInput.AlignVCenter
                            clip: true
                            focus: true
                            readOnly: !root.asks
                            // polkit decides: a one-time code may be shown, a password never is.
                            echoMode: root.flow?.responseVisible ? TextInput.Normal : TextInput.Password
                            passwordMaskDelay: 0
                            passwordCharacter: "*"
                            inputMethodHints: Qt.ImhSensitiveData | Qt.ImhHiddenText | Qt.ImhNoPredictiveText
                            color: root.c.fg
                            cursorDelegate: Item { Rectangle { visible: root.asks; x: 2; y: 8; width: 4; height: 32; color: root.c.hot } }
                            renderType: Text.NativeRendering
                            font { family: root.t.fonts.mono; pixelSize: 32; hintingPreference: Font.PreferNoHinting }
                            onAccepted: {
                                if (!root.asks) return;
                                root.flow.submit(text);
                                clear();
                            }
                            Keys.onEscapePressed: root.cancel()
                        }
                    }
                }
                Mono {
                    t: root.t
                    width: parent.width
                    wrapMode: Text.Wrap; maximumLineCount: 3
                    lineHeight: 38; lineHeightMode: Text.FixedHeight
                    readonly property string said: Notifs.clean(root.flow?.supplementaryMessage || (root.flow?.failed ? "That was not the password. Try again." : ""), 200)
                    text: said || "Nobody else gets to see it."
                    color: said ? root.c.hot : root.c.muted
                }
            }
            Row {
                anchors { right: parent.right; rightMargin: 24 }
                y: parent.height - 72
                spacing: 10
                Press { t: root.t; c: root.c; text: "Cancel"; onClicked: root.cancel() }
                Press { t: root.t; c: root.c; width: 130; text: "OK"; bold: true; dots: true; usable: root.asks; onClicked: input.accepted() }
            }
        }
    }
}
