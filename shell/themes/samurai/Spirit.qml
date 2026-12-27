import QtQuick
import qs.core
import qs.services
import "kit.js" as Kit

// The flame beside her knows how hard the machine works: calm, awake from 60 % on, burning when the processor is hot.
Flame {
    id: root
    folder: Themes.pictures + "samurai/pieces/"
    readonly property color ink: ({ calm: Kit.C.sea, awake: Kit.C.white, burning: Kit.C.red })[mood]
    // It does not go to and fro at the border.
    function look() {
        const was = mood;
        mood = Stats.cpuHeat >= (was === "burning" ? 74 : 82) ? "burning" : Stats.cpu >= (was === "calm" ? 60 : 45) ? "awake" : "calm";
    }
    Connections { target: Stats; function onCpuChanged() { root.look() } }
    Component.onCompleted: look()
}
