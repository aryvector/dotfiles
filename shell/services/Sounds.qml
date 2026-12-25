pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Short quiet sounds, off until the owner wants them (Choice.data.sounds). shell/sounds has one of each; a theme with a
// "sounds" part can bring its own in its folder sounds/, and what it leaves out comes from the shared ones.
Singleton {
    id: root
    readonly property bool on: Choice.data.sounds
    function set(on) { Choice.set({ sounds: on }) }
    // "notice", "critical", "timer" or "tick"
    function play(name) {
        if (!on || name === "tick" && tick.running) return;
        const own = Themes.source("sounds", Themes.now), files = [...own ? [`themes/${own}/sounds/`] : [], "sounds/"].map(folder => Quickshell.shellPath(folder + name + ".wav"));
        const command = ["sh", "-c", 'for f; do [ -e "$f" ] && exec pw-play --media-role Notification -P "{ node.name = aryshell-sound }" "$f"; done', "sh", ...files];
        if (name === "tick") tick.exec(command); else Quickshell.execDetached(command);
    }
    Process { id: tick }     // one at a time: a slider would start a hundred

    Connections { target: Audio; function onChanged(ofMicrophone) { if (!ofMicrophone && Audio.shows && !Busy.on) root.play("tick") } }
}
