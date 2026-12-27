import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services
import "kit.js" as Kit
import "skin.js" as Skin

// A program asks for the password. Above everything else, and notifications wait until it is gone. As on the lock screen a folded paper
// hangs on the cord for every letter, and the flame burns when it was wrong. What is typed goes to polkit and nowhere else, and the
// field is emptied at once.
PanelWindow {
    id: root
    required property var t
    readonly property var s: Skin.of(t, Look.light)
    readonly property var flow: Auth.flow
    readonly property bool wrong: !!flow?.failed && input.text === ""
    readonly property real unit: Math.min((screen?.height ?? 1440) / 1440, (screen?.width ?? 2560) / 1100)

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
    implicitWidth: 1080 * unit
    implicitHeight: 640 * unit
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "aryshell-prompt"

    Item {
        width: 1080; height: 640
        scale: root.unit
        transformOrigin: Item.TopLeft
        Draw {
            x: 90; y: 130; width: 900; height: 440
            pad: 60
            on: root.s
            draw: (c, w, h) => {
                Kit.claw(c, w + 50, h - 40, w * .3, h + 34, 56, 30); Kit.claw(c, -44, 150, 200, -30, 46, -20, Kit.SEAS);
                Kit.sheet(c, [[34, 0], [w, 0], [w, h - 34], [w - 34, h], [0, h], [0, 34]], root.s.sheet, () => {
                    Kit.poly(c, [[w * .66, 0], [w, 0], [w, h], [w * .48, h]], root.s.sheet2);
                    Kit.poly(c, [[w * .9, 0], [w, 0], [w, h], [w * .76, h]], root.s.sheet3);
                });
            }
        }
        Flame { x: 700; y: 20; scale: 0.72; transformOrigin: Item.TopLeft; folder: Themes.pictures + "samurai/pieces/"; mood: root.wrong ? "burning" : "calm" }
        Item {
            x: 90; y: 130; width: 900; height: 440
            Mono { x: 40; base: 46; s: root.s; color: root.s.accText; font.bold: true; text: "// a program asks" }
            Big { x: 40; base: 106; width: 560; s: root.s; font.pixelSize: 50; text: root.wrong ? "not that one" : "password" }
            Mono { x: 40; y: 126; width: 560; s: root.s; color: root.s.sub; font.pixelSize: 17; lineHeight: 1.2; wrapMode: Text.Wrap; maximumLineCount: 3; text: Notifs.clean(root.flow?.message ?? "", 300) }

            // The field: a groove with the papers over it. A one-time code that may be seen is written out.
            Lean {
                id: groove
                x: 40; y: 216; width: 820; height: 116; by: 14
                fill: root.s.well; edge: root.flow?.isResponseRequired ? root.s.acc : root.s.rest; line: 2
                readonly property bool bare: root.flow?.responseVisible ?? false
                readonly property int many: bare ? 0 : Math.min(20, input.text.length)
                readonly property real step: Math.min(56, 700 / Math.max(1, many))
                Draw {
                    visible: !groove.bare
                    anchors.fill: parent
                    pad: 20
                    on: [groove.many, root.s]
                    draw: (c, w) => {
                        for (let i = 0; i < groove.many; i++) {
                            const x = 46 + i * groove.step;
                            i === groove.many - 1 ? Kit.shide(c, x, 16, 32, 25, 3, [Kit.C.red, "#d5341b"], "#ff9a7c") : Kit.shide(c, x, 16, 32, 25, 3);
                        }
                        Kit.cord(c, [-10, 10], [w / 2, 18], [w + 10, 10], 15);
                    }
                }
                Rectangle { visible: !groove.bare && input.activeFocus; x: 40 + groove.many * groove.step; y: 32; width: 13; height: 58; color: root.s.caret }
                TextInput {
                    id: input
                    anchors { fill: parent; leftMargin: 40; rightMargin: 40 }
                    verticalAlignment: TextInput.AlignVCenter
                    clip: true
                    focus: true
                    readOnly: !root.flow?.isResponseRequired
                    // polkit decides: a one-time code may be shown, a password never is.
                    echoMode: groove.bare ? TextInput.Normal : TextInput.NoEcho
                    inputMethodHints: Qt.ImhSensitiveData | Qt.ImhHiddenText | Qt.ImhNoPredictiveText
                    color: root.s.fg
                    font { family: root.s.mono; pixelSize: 32; letterSpacing: 6 }
                    cursorDelegate: Rectangle { visible: groove.bare && input.activeFocus; width: 13; color: root.s.caret }
                    onAccepted: {
                        if (!root.flow?.isResponseRequired) return;
                        root.flow.submit(text);
                        clear();
                    }
                    Keys.onEscapePressed: root.cancel()
                }
            }
            Mono {
                x: 40; base: 398; width: 380
                s: root.s
                readonly property string said: Notifs.clean(root.flow?.supplementaryMessage || (root.flow?.failed ? "wrong password, type it again" : ""), 200)
                color: said ? root.s.accText : root.s.muted
                font.bold: !!said
                text: said || "for " + (root.flow?.selectedIdentity?.displayName ?? "you")
            }
            Row {
                x: 860 - width; y: 372
                spacing: 8
                Btn { s: root.s; height: 42; on: true; text: "allow, enter"; onClicked: input.accepted() }
                Btn { s: root.s; height: 42; text: "cancel, esc"; onClicked: root.cancel() }
            }
        }
    }
}
