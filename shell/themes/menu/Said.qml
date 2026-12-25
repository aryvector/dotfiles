import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services
import "skin.js" as Skin

// What the last command did: "do not disturb: on", in the lower right corner for two seconds. The mouse goes through it.
PanelWindow {
    id: root
    required property var t
    readonly property var s: Skin.of(t, Look.light)
    readonly property var c: s.now
    readonly property real unit: (screen?.height ?? 1440) / 1440
    readonly property var word: Command.word

    onWordChanged: {
        if (!word) return;
        if (!visible) screen = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0];
        stay.restart();
    }
    Timer { id: stay; interval: 2000 }

    visible: stay.running
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { bottom: true; right: true }
    margins { bottom: 28 * unit; right: 28 * unit }
    implicitWidth: (plate.width + 40) * unit
    implicitHeight: 76 * unit
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "aryshell-said"
    mask: Region {}

    Item {
        scale: root.unit
        transformOrigin: Item.TopLeft
        Plate {
            id: plate
            x: 28; y: 4
            width: name.width + says.width + 58; height: 56
            t: root.s
            Display {
                id: name
                x: 20
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, 420)
                elide: Text.ElideRight
                textFormat: Text.PlainText
                t: root.s
                text: root.word?.name ?? ""
                color: root.c.fg
                font.pixelSize: 28
            }
            Slant {
                lean: -plate.lean
                anchors { left: name.right; leftMargin: 18; top: parent.top; bottom: parent.bottom }
                width: says.width
                Text {
                    id: says
                    anchors.verticalCenter: parent.verticalCenter
                    textFormat: Text.PlainText
                    text: root.word?.says ?? ""
                    color: root.c.accText
                    font { family: root.t.fonts.mono; pixelSize: 16 }
                }
            }
        }
    }
}
