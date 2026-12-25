import QtQuick
import Quickshell
import qs.core
import qs.services

// The panel is a strip of paper, the dashboard her face from close by, and at the edges a comb of ink.
Scope {
    id: root
    required property var t
    required property var bar
    readonly property bool mine: Busy.sheetScreen === bar.screen?.name
    readonly property bool tall: bar.screen?.height > bar.screen?.width      // no room beside the launcher
    readonly property string on: bar.screen?.name ?? ""
    LazyLoader { active: root.mine && Busy.sheet === "config" || Busy.beside === root.bar.screen?.name && !root.tall; Panel { t: root.t; bar: root.bar } }
    LazyLoader { active: root.mine && Busy.sheet === "dashboard"; Dashboard { t: root.t; bar: root.bar } }
    EdgeSlider { t: root.t; screen: root.bar.screen; on: root.on; name: "vol"; right: true; value: Audio.speaker?.audio.volume ?? 0; dim: Audio.muted; usable: !!Audio.speaker
        onMoved: v => { Audio.speaker.audio.volume = v; Audio.speaker.audio.muted = false } }
    EdgeSlider { t: root.t; screen: root.bar.screen; on: root.on; name: "light"; right: false; value: Brightness.value; note: Brightness.note; usable: Switches.tools.includes("ddcutil")
        onOpenChanged: if (open) Brightness.look()
        onMoved: v => Brightness.put(v) }
}
