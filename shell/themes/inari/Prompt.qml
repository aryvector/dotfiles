import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services
import "cut.js" as Shapes

// A program asks for the password: a sheet in the middle of the screen, and she looks at who asks. Above everything else, and notifications
// wait until it is gone. Each letter is a small cut. What is typed goes to polkit and nowhere else, and the field is emptied at once.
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
    implicitWidth: 920 * unit
    implicitHeight: 640 * unit
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "aryshell-prompt"

    Item {
        width: 920; height: 640
        visible: root.visible      // see Cut.qml
        scale: root.unit
        transformOrigin: Item.TopLeft

        Item {
            id: sheet
            x: 30; y: Math.round((640 - height) / 2)
            width: 860; height: Math.max(430, words.height + 130)
            RectangularShadow { anchors.fill: parent; color: root.c.halo; blur: 22; spread: 2; opacity: 0.7 }
            Sheet { anchors.fill: parent; fill: root.c.bg; ink: root.c.rim; thick: 3 }
            Cut { path: Shapes.corner(sheet.width, 0, 28); fill: root.c.trail }
            // Her face, up to the stroke that cuts it off.
            Item {
                id: art
                x: 3; y: 3; width: 300; height: sheet.height - 6
                Cut { visible: !face.visible; path: face.path; fill: root.c.ghost }
                Fox { visible: !face.visible; x: 60; y: (parent.height - high) / 2; high: 150 }
                Photo { id: face; anchors.fill: parent; path: `M0 0H${art.width}L${art.width - 84} ${art.height}H20L0 ${art.height - 20}Z`; source: root.visible ? Themes.pictures + "inari/pieces/ask.jpg" : "" }
            }
            Slash { x1: 308; y1: -16; x2: 212; y2: sheet.height + 16; thick: 9 }
            Column {
                id: words
                x: 330; y: 24
                width: 496
                spacing: 4
                Big { t: root.t; size: 54; width: parent.width; text: "Prove it is you"; color: root.c.hot }
                Say { t: root.t; size: 24; width: parent.width; text: (root.flow?.selectedIdentity?.displayName ?? "") || Quickshell.env("USER"); color: root.c.muted }
                Say { t: root.t; width: parent.width; text: Notifs.clean(root.flow?.message ?? "", 300); wrapMode: Text.Wrap; maximumLineCount: 4; lineHeight: 34; lineHeightMode: Text.FixedHeight; color: root.c.fg }
                Mono { t: root.t; size: 18; topPadding: 4; width: parent.width; text: root.flow?.actionId ?? ""; color: root.c.muted }
                Item {
                    width: parent.width; height: 74
                    Rectangle { y: 66; width: parent.width; height: 2; color: root.asks ? root.c.rim : root.c.line }
                    TextInput {
                        id: input
                        readonly property bool shows: root.flow?.responseVisible ?? false
                        x: 10; y: 10
                        width: parent.width - 20; height: 54
                        verticalAlignment: TextInput.AlignVCenter
                        clip: true
                        focus: true
                        readOnly: !root.asks
                        // polkit decides: a one-time code may be shown, a password never is.
                        echoMode: shows ? TextInput.Normal : TextInput.Password
                        passwordMaskDelay: 0
                        inputMethodHints: Qt.ImhSensitiveData | Qt.ImhHiddenText | Qt.ImhNoPredictiveText
                        color: shows ? root.c.fg : "transparent"
                        selectionColor: shows ? root.c.lit : "transparent"
                        selectedTextColor: shows ? root.c.litFg : "transparent"
                        cursorDelegate: Item { Rectangle { visible: root.asks && input.shows; x: 2; y: 8; width: 4; height: 38; color: root.c.acc } }
                        font { family: root.t.fonts.text; pixelSize: 30; weight: Font.Bold }
                        onAccepted: {
                            if (!root.asks) return;
                            root.flow.submit(text);
                            clear();
                        }
                        Keys.onEscapePressed: root.cancel()
                    }
                    // One cut for each letter; a long one stands closer.
                    Item {
                        id: cuts
                        visible: !input.shows
                        x: 14; y: 18
                        readonly property real step: Math.min(36, (parent.width - 50) / Math.max(1, input.length))
                        Repeater { model: input.shows ? 0 : input.length; Slash { required property int index; x1: cuts.step * index; y1: 38; x2: x1 + 20; y2: 0; thick: 6; core: root.c.trail; glow: input.length < 20 } }
                        Rectangle { visible: root.asks; x: cuts.step * input.cursorPosition + 2; width: 4; height: 38; antialiasing: true; rotation: 28; color: root.c.hot }
                    }
                }
                Say {
                    t: root.t
                    width: parent.width
                    size: 24
                    wrapMode: Text.Wrap; maximumLineCount: 3
                    lineHeight: 33; lineHeightMode: Text.FixedHeight
                    readonly property string said: Notifs.clean(root.flow?.supplementaryMessage || (root.flow?.failed ? "That was not the password. Try again." : ""), 200)
                    text: said || "Nobody else gets to see it."
                    color: said ? root.c.acc : root.c.muted
                }
            }
            Row {
                x: 316; y: sheet.height - 88
                spacing: 14
                Press { t: root.t; c: root.c; width: 214; height: 60; size: 28; text: "allow"; main: true; usable: root.asks; onClicked: input.accepted() }
                Press { t: root.t; c: root.c; width: 214; height: 60; size: 28; text: "refuse"; onClicked: root.cancel() }
            }
        }
    }
}
