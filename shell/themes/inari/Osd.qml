import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// The volume after it changed: a slanted plate on a red one, with the light on a cut and the number in her writing. At the lower right
// above the bar, smaller over a film.
PanelWindow {
    id: root
    required property var t
    readonly property var c: Object.assign({}, t.dark, Look.light ? t.light : {})
    readonly property real unit: Math.min((screen?.height ?? 1440) / 1440, (screen?.width ?? 2560) / 2000)
    readonly property real size: unit * (Busy.on ? 0.5 : 1)
    property bool microphone: false
    readonly property bool off: microphone ? Audio.deaf : Audio.muted

    Connections {
        target: Audio
        function onChanged(ofMicrophone) {
            if (!Audio.shows) return;
            root.microphone = ofMicrophone;
            if (!root.visible) root.screen = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0];
            stay.restart();
        }
    }
    Timer { id: stay; interval: Audio.stay }

    visible: stay.running && Audio.shows
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { bottom: true; right: true }
    margins { bottom: (Busy.on ? 24 : 66) * unit; right: 24 * unit }
    implicitWidth: page.width * size
    implicitHeight: page.height * size
    WlrLayershell.layer: Busy.layer
    WlrLayershell.namespace: "aryshell-osd"
    mask: Region {}

    Item {
        id: page
        width: 676; height: 86
        visible: root.visible      // see Cut.qml
        scale: root.size
        transformOrigin: Item.TopLeft
        Slab { x: 8; y: 9; width: 666; height: 76; lean: 25; fill: root.c.red }
        Slab {
            width: 666; height: 76
            lean: 25
            fill: root.c.ground
            Sign { x: 48; y: 20; size: 36; name: root.microphone ? root.off ? "deaf" : "mic" : root.off ? "mute" : "vol"; ink: root.c.onGround; hole: root.c.ground }
            Say { visible: root.microphone || root.off; t: root.t; size: 29; x: 112; height: parent.height; verticalAlignment: Text.AlignVCenter; text: (root.microphone ? "microphone" : "sound") + (root.off ? " is off" : " is on"); color: root.c.onGround }
            Track { visible: !root.microphone && !root.off; t: root.t; c: root.c; x: 94; y: 10; width: 440; fixed: true; value: Audio.volume / 100 }
            Big { visible: !root.microphone && !root.off; t: root.t; size: 50; x: 530; width: 104; height: 74; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: Audio.volume; color: Audio.volume > 100 ? root.c.acc : root.c.groundHot }
        }
    }
}
