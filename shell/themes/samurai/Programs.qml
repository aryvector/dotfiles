import QtQuick
import Quickshell.Services.Pipewire
import qs.services

// The programs that play. It keeps its height, so that nothing under it moves when one of them stops.
Column {
    id: root
    required property var s
    property int lines: 3
    readonly property var all: Audio.programs.slice(0, 3)
    PwObjectTracker { objects: Audio.programs }
    Head { width: parent.width; s: root.s; text: "programs"; note: Audio.programs.length ? Audio.programs.length + " playing" : "nothing plays" }
    Repeater {
        model: root.lines
        Item {
            id: line
            required property int index
            readonly property var node: root.all[index] ?? null
            readonly property string name: node ? Notifs.clean(node.properties?.["application.name"] || node.nickname || node.name, 40) : ""
            width: root.width; height: 62
            Emblem { visible: !!line.node; y: 6; width: 44; height: 44; s: root.s; app: Apps.named(line.name, line.name, "") }
            Slide {
                visible: !!line.node
                x: 60; width: parent.width - 68
                s: root.s
                name: line.name.toLowerCase()
                value: line.node?.audio?.volume ?? 0
                says: Math.round(100 * value) + " %"
                dim: line.node?.audio?.muted ?? false
                onMoved: value => { if (line.node?.audio) line.node.audio.volume = value }
            }
        }
    }
}
