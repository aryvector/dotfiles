import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// A program asks for the password: a window that burns in the middle of the screen. Above everything else, and notifications wait until it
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
        visible: root.visible      // see Cut.qml
        scale: root.unit
        transformOrigin: Item.TopLeft

        Win {
            t: root.t; c: root.c
            active: true
            title: "password"
            size: 60; head: 70; seed: 5
            x: 24; y: Math.round((640 - height) / 2)
            width: 792; height: words.height + head + 132
            buttons: [["close", root.cancel]]
            Eye { c: root.c; r: 52; count: 4; seed: 4; x: 28; y: 28; socket: root.c.steps !== "" }
            Column {
                id: words
                x: 164; y: 22
                width: 582
                spacing: 4
                Big { t: root.t; size: 32; width: parent.width; text: (root.flow?.selectedIdentity?.displayName ?? "") || Quickshell.env("USER"); color: root.c.fg }
                Say { t: root.t; width: parent.width; text: Notifs.clean(root.flow?.message ?? "", 300); wrapMode: Text.Wrap; maximumLineCount: 4; lineHeight: 36; lineHeightMode: Text.FixedHeight; color: root.c.fg }
                Mono { t: root.t; size: 18; topPadding: 4; width: parent.width; text: root.flow?.actionId ?? ""; color: root.c.muted }
                Item {
                    width: parent.width; height: 92
                    Field {
                        c: root.c
                        hot: root.asks
                        y: 14; width: parent.width; height: 66
                        TextInput {
                            id: input
                            x: 14
                            width: parent.width - 28; height: 54
                            verticalAlignment: TextInput.AlignVCenter
                            clip: true
                            focus: true
                            readOnly: !root.asks
                            // polkit decides: a one-time code may be shown, a password never is.
                            echoMode: root.flow?.responseVisible ? TextInput.Normal : TextInput.Password
                            passwordMaskDelay: 0
                            passwordCharacter: "●"
                            inputMethodHints: Qt.ImhSensitiveData | Qt.ImhHiddenText | Qt.ImhNoPredictiveText
                            color: root.c.fg
                            cursorDelegate: Item { Rectangle { visible: root.asks; x: 2; y: 8; width: 5; height: 38; color: root.c.steps ? root.c.acc : root.c.hot } }
                            font { family: root.t.fonts.text; pixelSize: 30; weight: Font.Bold }
                            onAccepted: {
                                if (!root.asks) return;
                                root.flow.submit(text);
                                clear();
                            }
                            Keys.onEscapePressed: root.cancel()
                        }
                    }
                }
                Say {
                    t: root.t
                    width: parent.width
                    wrapMode: Text.Wrap; maximumLineCount: 3
                    lineHeight: 36; lineHeightMode: Text.FixedHeight
                    readonly property string said: Notifs.clean(root.flow?.supplementaryMessage || (root.flow?.failed ? "That was not the password. Try again." : ""), 200)
                    text: said || "Nobody else gets to see it."
                    color: said ? root.c.hot : root.c.muted
                }
            }
            Row {
                anchors { right: parent.right; rightMargin: 28 }
                y: parent.height - 78
                spacing: 12
                Press { t: root.t; c: root.c; text: "cancel"; onClicked: root.cancel() }
                Press { t: root.t; c: root.c; width: 130; text: "ok"; main: true; usable: root.asks; onClicked: input.accepted() }
            }
        }
    }
}
