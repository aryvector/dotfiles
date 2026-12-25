import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// A program asks for the password: a sheet of paper with a dark band in it, where one eye opens for each character.
// Above everything else, and notifications wait until it is gone. What is typed goes to polkit and nowhere else, and the
// field is emptied at once.
PanelWindow {
    id: root
    required property var t
    readonly property var k: Object.assign({}, t, { c: Object.assign({}, t.dark, t.light) })
    readonly property var night: Object.assign({}, t, { c: t.dark })
    readonly property var c: k.c
    readonly property var flow: Auth.flow
    readonly property real unit: (screen?.height ?? 1440) / 1440
    readonly property string problem: Notifs.clean(flow?.supplementaryMessage || (flow?.failed ? "that was not right, try again" : ""), 200)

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
    implicitWidth: 660 * unit
    implicitHeight: frame.height * unit
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "aryshell-prompt"

    Rectangle {
        id: frame
        width: 660; height: words.y + words.height + 28
        scale: root.unit
        transformOrigin: Item.TopLeft
        color: root.c.bg
        border { width: 2; color: root.c.fg }
        Rectangle { width: parent.width; height: 4; color: root.c.deep }
        Mono { k: root.k; x: 32; y: 24; text: "// password"; color: root.c.muted; font.pixelSize: 14 }
        Mono { k: root.k; anchors { right: parent.right; rightMargin: 32 } y: 24; text: "for " + Notifs.clean(root.flow?.selectedIdentity?.displayName ?? "", 40); color: root.c.muted; font.pixelSize: 14 }

        Column {
            id: words
            x: 32; y: 54
            width: parent.width - 64
            spacing: 16

            Brush {
                k: root.k
                width: parent.width
                text: Notifs.clean(root.flow?.message ?? "", 300)
                wrapMode: Text.Wrap
                maximumLineCount: 4
                elide: Text.ElideRight
                font.pixelSize: 24
            }
            Mono { k: root.k; width: parent.width; text: root.flow?.actionId ?? ""; color: root.c.muted; font.pixelSize: 14 }
            Rectangle {
                width: parent.width
                height: 96
                color: root.night.c.bg
                Watchers {
                    visible: !root.flow?.responseVisible
                    x: 24; anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - 48
                    size: 56
                    k: root.night
                    typed: input.length
                    wrong: !!root.problem && !input.length
                    asking: !!root.flow?.isResponseRequired
                }
                TextInput {
                    id: input
                    anchors { fill: parent; leftMargin: 28; rightMargin: 28 }
                    verticalAlignment: TextInput.AlignVCenter
                    clip: true
                    focus: true
                    readOnly: !root.flow?.isResponseRequired
                    // polkit decides: a one-time code may be shown, a password never is. The eyes stand for it.
                    readonly property bool plain: root.flow?.responseVisible ?? false
                    echoMode: plain ? TextInput.Normal : TextInput.NoEcho
                    inputMethodHints: Qt.ImhSensitiveData | Qt.ImhHiddenText | Qt.ImhNoPredictiveText
                    color: root.night.c.fg
                    cursorDelegate: Rectangle { width: 4; color: root.c.deep; visible: input.plain && !input.readOnly }
                    font { family: root.k.fonts.mono; pixelSize: 26; letterSpacing: 4 }
                    onAccepted: {
                        if (!root.flow?.isResponseRequired) return;
                        root.flow.submit(text);
                        clear();
                    }
                    Keys.onEscapePressed: root.cancel()
                }
            }
            Mono {
                k: root.k
                width: parent.width
                text: root.problem || "one eye opens for each character · enter allows · esc cancels"
                color: root.problem ? root.c.fg : root.c.muted
                font.bold: !!root.problem
            }
            Row {
                spacing: 8
                Btn { k: root.k; text: "allow"; on: true; onClicked: input.accepted() }
                Btn { k: root.k; text: "cancel"; onClicked: root.cancel() }
            }
        }
    }
}
