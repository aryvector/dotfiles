import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services
import "Words.js" as Words

// The dock: one sticker for each app with a window, on every workspace. A stack is an app with several. The letter is its
// key together with Super, as Hyprland has it right now. After the line the apps that have a key and are not open.
// A click goes there; on a stack its windows fan out. The middle
// button closes the window used last, the right one shows what can be done with it. It leaves the screen's edge to itself, so no window lies under it.
PanelWindow {
    id: root
    required property var t
    required property var c
    signal offer(var w, Item item)   // what can be done with a window
    property bool hidden: false      // the large one of the window switcher stands here
    readonly property real unit: Math.min((screen?.height ?? 1440) / 1440, (screen?.width ?? 2560) / 2000)
    readonly property var open: Words.stickers(Hyprland.toplevels.values.filter(w => w.workspace), Apps.of, Windows.age)
    readonly property string front: { const w = Windows.front, app = w ? Apps.of(w) : null; return w ? app.emblem || app.name : "" }
    readonly property var letters: Words.letters(Binds.list)
    readonly property var closed: Words.closed(open, Command.apps, key => letters[key])
    // Not at once: the service answers nobody before it is complete itself.
    // A busy start needs more than one try: 0.4, 0.8, 1.6 s and so on, until the keys are there.
    Timer { interval: 400; running: !Binds.list.length; repeat: true; onTriggered: { interval = Math.min(60000, interval * 2); Binds.refresh() } }

    color: "transparent"
    anchors.bottom: true
    margins.bottom: 14 * unit
    exclusiveZone: Math.round(112 * unit) - margins.bottom    // Hyprland adds the margin
    implicitWidth: (row.width + 48 + 12) * unit
    implicitHeight: 104 * unit
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "aryshell-dock"

    Item {
        width: root.width / root.unit; height: 104
        scale: root.unit
        transformOrigin: Item.TopLeft
        visible: !root.hidden
        Rectangle { visible: Look.light; x: 11; y: 11; width: row.width + 48; height: 92; radius: 26; color: root.c.ink }
        Rectangle { x: 6; y: 6; width: row.width + 48; height: 92; radius: 26; color: root.c.card; border { width: 3; color: root.c.edge } }
        Row {
            id: row
            x: 30; y: 18
            spacing: 18
            Repeater {
                model: root.open
                Stack {
                    id: one
                    required property var modelData
                    t: root.t
                    app: modelData.app
                    count: modelData.windows.length
                    letter: root.letters[modelData.key] ?? ""
                    lit: over.containsMouse
                    Rectangle { visible: one.modelData.key === root.front; x: 14; y: -14; width: 40; height: 6; radius: 3; color: root.t.dark.acc; border { width: Look.light ? 1.5 : 0; color: root.c.ink } }
                    MouseArea {
                        id: over
                        anchors { fill: parent; margins: -9 }
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                        onClicked: event => {
                            if (event.button === Qt.MiddleButton) return Windows.close(one.modelData.windows[0]);
                            if (event.button === Qt.RightButton) return root.offer(one.modelData.windows[0], one);
                            // When the window switcher is another theme's, the click goes to the window at once.
                            const fans = Themes.sourceOf("WindowSwitcher", Themes.now) === "sticker" && !Busy.on, all = one.modelData.windows;
                            if (fans && all.length > 1) return Hyprland.dispatch(`hl.dsp.event("aryshell stickers 0x${all[0].address}")`);
                            Windows.go(all.find(w => w !== Windows.active) ?? all[0]);
                        }
                    }
                }
            }
            Rectangle { visible: root.open.length > 0 && root.closed.length > 0; anchors.verticalCenter: parent.verticalCenter; width: 3; height: 48; radius: 2; color: root.c.line }
            Repeater {
                model: root.closed
                Stack {
                    required property var modelData
                    t: root.t
                    app: modelData.app
                    letter: root.letters[modelData.app.emblem] ?? ""
                    faded: !start.containsMouse
                    MouseArea { id: start; anchors { fill: parent; margins: -9 } hoverEnabled: true; onClicked: Command.run(modelData) }
                }
            }
            Mono { t: root.t; visible: !root.open.length && !root.closed.length; height: 68; verticalAlignment: Text.AlignVCenter; text: "super + space opens the first one"; color: root.c.muted }
        }
    }
}
