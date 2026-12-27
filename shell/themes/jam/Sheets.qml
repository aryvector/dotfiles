import QtQuick
import Quickshell
import qs.services

// The two screens the owner opens from the bar of this monitor, and the sliders at its edges. Nothing exists while it is closed.
Scope {
    id: root
    required property var t
    required property var bar
    readonly property bool mine: Busy.sheetScreen === bar.screen?.name
    LazyLoader { active: root.mine && Busy.sheet === "config"; Panel { t: root.t; bar: root.bar } }
    // Beside the launcher. In pieces, or its first frames would wait for this.
    LazyLoader { activeAsync: Busy.beside !== "" && Busy.beside === root.bar.screen?.name && root.bar.screen.width >= 1.55 * root.bar.screen.height; Panel { t: root.t; bar: root.bar } }
    LazyLoader { active: root.mine && Busy.sheet === "dashboard"; Dashboard { t: root.t; bar: root.bar } }
    EdgeSlider { t: root.t; screen: root.bar.screen; on: root.bar.screen?.name ?? ""; name: "vol"; sign: Audio.muted ? "mute" : "vol"; right: true; value: (Audio.speaker?.audio.volume ?? 0); dim: Audio.muted; usable: !!Audio.speaker
        onMoved: v => { Audio.speaker.audio.volume = v; Audio.speaker.audio.muted = false } }
    EdgeSlider { t: root.t; screen: root.bar.screen; on: root.bar.screen?.name ?? ""; name: "light"; sign: "sun"; right: false; value: Brightness.value; note: Brightness.note; usable: Switches.tools.includes("ddcutil")
        onOpenChanged: if (open) Brightness.look()
        onMoved: v => Brightness.put(v) }
}
