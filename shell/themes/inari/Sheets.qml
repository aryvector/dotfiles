import QtQuick
import Quickshell
import qs.core
import qs.services
import "../menu" as Menu

// Settings and the dashboard, on the screen the owner asked on, and the sliders at its edges. Nothing exists while they are closed.
Scope {
    id: root
    required property var t
    required property var bar
    readonly property bool mine: Busy.sheetScreen === bar.screen?.name
    LazyLoader { active: root.mine && Busy.sheet === "config" || Busy.beside === root.bar.screen?.name; Panel { t: root.t; bar: root.bar } }
    LazyLoader { active: root.mine && Busy.sheet === "dashboard"; Dashboard { t: root.t; bar: root.bar } }
    EdgeSlider { t: root.t; screen: root.bar.screen; on: root.bar.screen?.name ?? ""; name: "sound"; right: true; value: Audio.speaker?.audio.volume ?? 0; dim: Audio.muted; usable: !!Audio.speaker
        onMoved: v => { Audio.speaker.audio.volume = v; Audio.speaker.audio.muted = false } }
    EdgeSlider { t: root.t; screen: root.bar.screen; on: root.bar.screen?.name ?? ""; name: "light"; right: false; value: Brightness.value; note: Brightness.note; usable: Switches.tools.includes("ddcutil")
        onOpenChanged: if (open) Brightness.look()
        onMoved: v => Brightness.put(v) }
}
