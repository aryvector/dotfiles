import QtQuick
import Quickshell
import qs.services

// What the owner opens on this screen: the switches on Super+X, the mat with everything on it on Super+Shift+X.
Scope {
    id: root
    required property var t
    required property var bar
    readonly property bool mine: Busy.sheetScreen === bar.screen?.name
    LazyLoader { active: root.mine && Busy.sheet === "config"; Panel { t: root.t; bar: root.bar } }
    // Beside the launcher. In pieces, or its first frames would wait for this.
    LazyLoader { activeAsync: Busy.beside !== "" && Busy.beside === root.bar.screen?.name; Panel { t: root.t; bar: root.bar } }
    LazyLoader { active: root.mine && Busy.sheet === "dashboard"; Dashboard { t: root.t; bar: root.bar } }
}
