import QtQuick
import Quickshell.Hyprland
import qs.services

// Every workspace as a small screen with its windows where they stand. A click on a window goes to it, beside one to the workspace.
Item {
    id: root
    required property var t
    required property var g
    readonly property var c: t.dark
    readonly property var teams: Windows.teams.slice(0, 9)
    readonly property int columns: teams.length > 4 ? 3 : 2
    readonly property real wide: (width - 36 * (columns - 1)) / columns
    readonly property int count: teams.reduce((n, team) => n + team.windows.length, 0)
    Component.onCompleted: Hyprland.refreshToplevels()

    Grid {
        columns: root.columns
        columnSpacing: 36
        rowSpacing: 30
        Repeater {
            model: root.teams
            Item {
                id: team
                required property var modelData
                required property int index
                readonly property bool here: index === Windows.current
                readonly property var screen: Hyprland.workspaces.values.find(s => Windows.idOf(s) === modelData.id)?.monitor ?? Hyprland.focusedMonitor
                readonly property int secret: modelData.windows.filter(w => Apps.of(w).emblem === "bitwarden").length
                function depth(w) { return w.lastIpcObject.fullscreen ? 2 : w.lastIpcObject.floating ? 1 : 0 }
                readonly property real k: root.wide / ((screen?.width ?? 2560) / (screen?.scale ?? 1))
                readonly property real tall: (screen?.height ?? 1440) / (screen?.scale ?? 1) * k
                width: root.wide; height: tall + 66
                MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: { const s = team.modelData; Busy.sheet = ""; Windows.enter(s) } }
                Rectangle { y: 66; width: parent.width; height: team.tall; antialiasing: true; color: root.c.card }
                Display { visible: !team.modelData.windows.length; t: root.t; x: 28; y: 66 + team.tall - 28 - font.pixelSize; text: "empty"; color: root.c.line; font.pixelSize: 0.36 * team.tall }
                Item {
                    y: 66
                    width: parent.width; height: team.tall
                    clip: true
                    Repeater {
                        // As they lie on the desktop: what floats over what is tiled, fullscreen over both.
                        model: [...team.modelData.windows].reverse().sort((a, b) => team.depth(a) - team.depth(b))
                        Item {
                            id: win
                            required property var modelData
                            readonly property var at: modelData.lastIpcObject
                            readonly property var app: Apps.of(modelData)
                            visible: !!at.at
                            x: ((at.at?.[0] ?? 0) - (team.screen?.x ?? 0)) * team.k + 3
                            y: ((at.at?.[1] ?? 0) - (team.screen?.y ?? 0)) * team.k + 3
                            width: Math.max(40, (at.size?.[0] ?? 0) * team.k - 6)
                            height: Math.max(30, (at.size?.[1] ?? 0) * team.k - 6)
                            Rectangle { anchors.fill: parent; antialiasing: true; color: root.c.bg }
                            // One still for each.
                            WindowView { id: still; anchors.fill: parent; w: win.modelData; capture: root.count <= 16 }
                            Rectangle { anchors.fill: parent; antialiasing: true; color: "transparent"; border { width: near.containsMouse ? 6 : 3; color: near.containsMouse || win.modelData === Windows.front ? root.c.acc : root.c.fg } }
                            Emblem { visible: !still.hasContent; t: root.t; w: win.modelData; anchors.centerIn: parent; width: Math.min(96, parent.height * 0.6, parent.width * 0.6); height: width }
                            Rectangle {
                                anchors { left: parent.left; bottom: parent.bottom }
                                width: Math.min(parent.width, name.implicitWidth + 24); height: 32
                                antialiasing: true
                                color: near.containsMouse ? root.c.acc : root.c.fg
                                Display { id: name; t: root.t; x: 12; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, win.width - 24); elide: Text.ElideRight; text: win.app.name; color: root.c.bg; font.pixelSize: 22 }
                            }
                            MouseArea { id: near; anchors.fill: parent; hoverEnabled: true; onClicked: { Busy.sheet = ""; Hyprland.dispatch(`hl.dsp.focus({ window = "address:0x${win.modelData.address}" })`) } }
                        }
                    }
                }
                Rectangle { y: 66; width: parent.width; height: team.tall; antialiasing: true; color: "transparent"; border { width: team.here ? 8 : 4; color: team.here || over.containsMouse ? root.c.acc : root.g.fg } }
                Rectangle {
                    width: label.width + 40; height: 66
                    antialiasing: true
                    color: team.here || over.containsMouse ? root.c.acc : root.g.fg
                    Row {
                        id: label
                        x: 20; y: 10
                        spacing: 14
                        Display { t: root.t; text: team.modelData.mark; color: team.here || over.containsMouse ? root.c.bg : root.g.bg; font.pixelSize: 48 }
                        Display { visible: team.modelData.name !== team.modelData.mark; t: root.t; y: 12; text: team.modelData.name; color: team.here || over.containsMouse ? root.c.bg : root.g.bg; font.pixelSize: 34 }
                    }
                }
                Mono { t: root.t; up: true; anchors { right: parent.right; rightMargin: 4 } y: 34; text: team.modelData.windows.length ? team.modelData.windows.length + " open" + (team.secret ? ` · ${team.secret} private` : "") : "empty"; color: root.g.muted }
            }
        }
    }
}
