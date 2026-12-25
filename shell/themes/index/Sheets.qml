import QtQuick
import Quickshell
import qs.core
import qs.services

// What the owner opens from the bar of this monitor: control, the dashboard, and the sliders at the edges.
Scope {
    id: root
    required property var t
    required property var bar
    readonly property bool mine: Busy.sheetScreen === bar.screen?.name
    LazyLoader { active: root.mine && Busy.sheet === "config"; Panel { t: root.t; bar: root.bar } }
    LazyLoader { activeAsync: Busy.beside !== "" && Busy.beside === root.bar.screen?.name && root.bar.screen.width >= 1.33 * root.bar.screen.height; Panel { t: root.t; bar: root.bar } }      // beside the launcher
    LazyLoader { active: root.mine && Busy.sheet === "dashboard"; Dashboard { t: root.t; bar: root.bar } }
    Edge { t: root.t; screen: root.bar.screen; on: root.bar.screen?.name ?? ""; name: "volume"; right: true; value: Audio.speaker?.audio?.volume ?? 0; dim: Audio.muted; usable: !!Audio.speaker
        onMoved: v => { Audio.speaker.audio.volume = v; Audio.speaker.audio.muted = false } }
    Edge { t: root.t; screen: root.bar.screen; on: root.bar.screen?.name ?? ""; name: "light"; right: false; value: Brightness.value; note: Brightness.note; usable: Switches.tools.includes("ddcutil")
        onOpenChanged: if (open) Brightness.look()
        onMoved: v => Brightness.put(v) }
}
