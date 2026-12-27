import QtQuick
import Quickshell
import Quickshell.Wayland

// The word for what is under the pointer in a bar, in a window beside the bar that is only there meanwhile. It takes no click
// and no key. `look` is how the theme draws it: an item with a property `text`.
Scope {
    id: root
    property var bar: null           // the window of the bar
    property bool above: false       // the bar stands at the lower edge
    property real reach              // how far the bar comes into the screen, and the space between them
    property Component look
    property var at: null            // an item with a `word`
    property bool ready: false       // the pointer has rested; from then on the next word comes at once
    readonly property real unit: Math.min((bar?.screen?.height ?? 1440) / 1440, (bar?.screen?.width ?? 2560) / 2000)

    function over(item, on) { if (on) at = item; else if (at === item) at = null }
    onAtChanged: { if (at) { leaves.stop(); if (!ready) rests.restart() } else { rests.stop(); leaves.restart() } }
    Timer { id: rests; interval: 350; onTriggered: root.ready = true }
    Timer { id: leaves; interval: 300; onTriggered: root.ready = false }

    LazyLoader {
        active: root.ready && !!root.at?.word && !!root.bar && !Busy.popout && !Busy.on
        PanelWindow {
            id: window
            readonly property real middle: root.at ? root.at.mapToItem(null, root.at.width / 2, 0).x : 0
            screen: root.bar.screen
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            anchors { left: true; top: !root.above; bottom: root.above }
            margins { left: Math.max(6, Math.min(screen.width - implicitWidth - 6, middle - implicitWidth / 2)); top: root.reach * root.unit; bottom: root.reach * root.unit }
            implicitWidth: Math.max(1, words.width * root.unit)
            implicitHeight: Math.max(1, words.height * root.unit)
            mask: Region {}
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.namespace: "aryshell-word"
            Loader { id: words; scale: root.unit; transformOrigin: Item.TopLeft; sourceComponent: root.look; onLoaded: item.text = Qt.binding(() => root.at?.word ?? "") }
        }
    }
}
