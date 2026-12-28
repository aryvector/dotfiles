import QtQuick
import Quickshell

// Around everything on a strip above a tiled window that takes the mouse. In the gap between two windows Hyprland gives the pointer to
// one of them and never to the desktop below. So what stands in here lies, at the same place and size, in a window above all
// others, which lets everything else through. It draws nothing: the drawing belongs outside of it, or it covers floating windows.
Item {
    id: root
    default property alias content: inside.data
    readonly property alias inside: inside
    readonly property alias hovered: near.hovered
    property bool above: true     // false: it stays where it is, for a drawing that also stands in windows of our own
    readonly property string screen: QsWindow.window?.screen?.name ?? ""
    readonly property Item place: above ? Reaches.places[screen] ?? null : null
    // It reads where everything around it stands, to be asked again when that moves.
    readonly property rect spot: { let moved = 0; for (let i = root; i; i = i.parent) moved += i.x + i.y + i.width + i.height + i.scale; return isNaN(moved) ? Qt.rect(0, 0, 0, 0) : root.mapToItem(null, 0, 0, width, height) }
    Component.onCompleted: if (above) Reaches.add(root)
    Component.onDestruction: Reaches.drop(root)
    Item {
        id: inside
        parent: root.place ?? root
        visible: root.visible
        x: root.place ? root.spot.x : 0; y: root.place ? root.spot.y : 0
        width: root.width; height: root.height
        scale: root.place && root.width ? root.spot.width / root.width : 1
        transformOrigin: Item.TopLeft
        HoverHandler { id: near }
    }
}
