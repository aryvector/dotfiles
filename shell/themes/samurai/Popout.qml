import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.services
import "kit.js" as Kit

// What a sign of the bar opens: a sheet that hangs under it. Esc, a click elsewhere or the sign again closes it.
PanelWindow {
    id: root
    required property var s
    required property var bar          // the window of the bar
    property real middle: 0            // where the sign is, in units
    property real wide: 600
    property string title
    property string link               // the words at the right of the title, to click
    default property alias content: inside.data
    readonly property real unit: Math.min((screen?.height ?? 1440) / 1440, (screen?.width ?? 2560) / 2000)
    readonly property real room: (screen?.width ?? 2560) / unit

    signal key(var event)
    signal linked

    onVisibleChanged: {
        if (visible) {
            if (Busy.popout) Busy.popout.visible = false;
            Busy.popout = root;
        } else if (Busy.popout === root) Busy.popout = null;
    }
    function toggle(item) {
        if (visible) return visible = false;
        middle = item.mapToItem(null, item.width / 2, 0).x / unit;
        visible = true;
    }

    visible: false
    screen: bar?.screen ?? null
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; left: true }
    margins { top: 42 * unit; left: Math.max(0, Math.min(room - wide - 72, middle - wide / 2 - 50)) * unit }
    implicitWidth: (wide + 90) * unit
    implicitHeight: sheet.height * unit
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    WlrLayershell.namespace: "aryshell-popout"
    mask: Region { x: 36 * root.unit; width: (root.wide + 28) * root.unit; height: root.height - 40 * root.unit }

    HyprlandFocusGrab { active: root.visible; windows: [root, root.bar]; onCleared: root.visible = false }

    Item {
        id: sheet
        readonly property real tall: Math.min(12 + 64 + inside.childrenRect.height + 26, 1440 * (root.screen?.height ?? 1440) / 1440 / root.unit - 110)
        width: root.wide + 90; height: tall + 44
        scale: root.unit
        transformOrigin: Item.TopLeft
        focus: true
        Keys.onPressed: event => { if (event.key === Qt.Key_Escape) root.visible = false; else root.key(event) }
        Draw {
            anchors.fill: parent
            on: [root.s, sheet.tall]
            draw: c => {
                const C = Kit.C, s = root.s, x = 50, y = 12, w = root.wide, h = sheet.tall - y;
                Kit.slash(c, x - 46, y + h + 26, x + w * .7, y + h - 8, 44);
                Kit.claw(c, x + w - 6, y + h * .5, x + w + 30, y + h + 20, 38, -10, Kit.SEAS);
                Kit.sheet(c, [[x - 14, y - 26], [x + w + 14, y - 26], [x + w, y + 30], [x + w, y + h - 34], [x + w - 26, y + h], [x, y + h]], s.sheet,
                    () => Kit.poly(c, [[x + w - 150, y - 12], [x + w + 11, y - 12], [x + w - 2, y + 30], [x + w - 2, y + h * .6]], s.sheet3));
            }
        }
        Big { s: root.s; x: 78; base: 54; text: root.title }
        Mono {
            s: root.s; end: 22 + root.wide; base: 52
            color: at.containsMouse ? root.s.fg : root.s.gold
            font { pixelSize: 15; bold: true }
            text: root.link
            MouseArea { id: at; anchors { fill: parent; margins: -10 } hoverEnabled: true; onClicked: root.linked() }
        }
        Item { id: inside; x: 70; y: 76; width: root.wide - 40; height: sheet.tall - y - 26; clip: childrenRect.height > height }
    }
}
