import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// The volume after it changed: the rings of an eye light up from the middle, and the number is as large
// as in the titles. At the lower right above the bar, smaller over a film.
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
    margins { bottom: (Busy.on ? 24 : 88) * unit; right: 24 * unit }
    implicitWidth: page.width * size
    implicitHeight: 236 * size
    WlrLayershell.layer: Busy.layer
    WlrLayershell.namespace: "aryshell-osd"
    mask: Region {}

    Item {
        id: page
        // Three digits, so that nothing moves while it gets louder.
        width: 236 + 24 + (root.microphone ? 330 : 270); height: 236
        visible: root.visible      // see Cut.qml
        scale: root.size
        transformOrigin: Item.TopLeft
        Rectangle { x: 4; y: 4; width: 228; height: 228; radius: 114; color: root.c.ground }
        Repeater {
            model: 8
            Rectangle {
                required property int index       // from the middle
                readonly property bool lit: !root.off && (root.microphone || index < Math.round(Audio.volume * 8 / 100))
                anchors.centerIn: ring
                width: 24 + 26 * index; height: width; radius: width / 2
                color: index ? "transparent" : lit ? root.c.eye : root.c.groundCard
                border { width: 8; color: lit ? Audio.volume > 100 && !root.microphone ? root.c.groundHot : root.c.eye : root.c.groundCard }
            }
        }
        Item { id: ring; x: 4; y: 4; width: 228; height: 228 }
        // Words that stand on whatever is there: with a black edge.
        component Edged: Item {
            id: edged
            property string text
            property int size: 100
            property int edge: 6
            property string family: root.t.fonts.display
            width: word.implicitWidth; height: word.implicitHeight
            Repeater { model: 12; Text { required property int index; x: edged.edge * Math.cos(index * Math.PI / 6); y: edged.edge * Math.sin(index * Math.PI / 6); text: edged.text; font: word.font; color: root.c.ground } }
            Text { id: word; text: edged.text; color: root.c.onGround; font { family: edged.family; pixelSize: edged.size; bold: edged.size < 40 } }
        }
        Edged { x: 256; y: 30; size: root.microphone || root.off ? 72 : 104; text: root.microphone ? root.off ? "off" : "on" : root.off ? "off" : Audio.volume }
        Edged { x: 258; y: 168; size: 28; edge: 4; family: root.t.fonts.text; text: root.microphone ? root.off ? "nobody hears you" : "the microphone hears you" : "sound" }
    }
}
