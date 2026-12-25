import QtQuick
import Quickshell
import qs.services

// What the owner opens on this screen: the colophon on Super+X and beside the index, the jacket on Super+Shift+X. There are no sliders at
// the edges: the thumb index stands there.
Scope {
    id: root
    required property var t
    required property var bar
    readonly property bool mine: Busy.sheetScreen === bar.screen?.name
    LazyLoader { active: root.mine && Busy.sheet === "config" || Busy.beside === root.bar.screen?.name; Panel { t: root.t; bar: root.bar } }
    LazyLoader { active: root.mine && Busy.sheet === "dashboard"; Dashboard { t: root.t; bar: root.bar } }
}
