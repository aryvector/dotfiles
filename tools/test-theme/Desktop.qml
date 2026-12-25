import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core

PanelWindow {
    id: root
    required property var t
    required property var modelData
    readonly property var c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark
    screen: modelData
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "aryshell-desktop"
    color: c.bg
    Image { id: picture; anchors.fill: parent; fillMode: Image.PreserveAspectCrop; asynchronous: true; source: Look.picture("test") }
    readonly property bool ready: picture.status !== Image.Loading
    Part { name: "Clock"; fit: true; visible: Look.shows("clock"); x: 200; y: 200; width: 700; height: 264 }
}
