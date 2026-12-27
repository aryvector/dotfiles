import QtQuick
import Quickshell
import qs.core
import qs.services

// What the owner opens on this screen: the label with the switches on Super+X, the sheet with the whole day printed on it on Super+Shift+X.
Scope {
    id: root
    required property var t
    required property var bar
    readonly property string name: bar.screen?.name ?? ""
    readonly property bool mine: Busy.sheetScreen === name
    LazyLoader { active: root.mine && Busy.sheet === "config"; Panel { t: root.t; bar: root.bar } }
    // Beside the launcher. In pieces, or its first frames would wait for this.
    LazyLoader { activeAsync: Busy.beside !== "" && Busy.beside === root.name; Panel { t: root.t; bar: root.bar } }
    LazyLoader { active: root.mine && Busy.sheet === "dashboard"; Dashboard { t: root.t; bar: root.bar } }
    EdgeSlider { t: root.t; screen: root.bar.screen; on: root.name; label: "volume"; sign: Audio.muted ? "mute" : "sound"; right: true; value: Audio.speaker?.audio?.volume ?? 0; asleep: Audio.muted; usable: !!Audio.speaker
        onMoved: v => { Audio.speaker.audio.volume = v; Audio.speaker.audio.muted = false } }
    EdgeSlider { t: root.t; screen: root.bar.screen; on: root.name; label: "brightness"; sign: "sun"; right: false; value: Brightness.value; note: Brightness.note; usable: Switches.tools.includes("ddcutil")
        onOpenChanged: if (open) Brightness.look(); onMoved: v => Brightness.put(v) }
}
