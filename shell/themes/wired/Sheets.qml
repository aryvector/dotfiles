import QtQuick
import Quickshell
import qs.services

// Config and the dashboard, on the screen the owner asked on, and config beside the launcher. Nothing exists while they are closed.
// shortcut: no sliders at the edges of the screen: the wheel on "vol" and config do the same.
Scope {
    id: root
    required property var t
    required property var bar
    readonly property bool mine: Busy.sheetScreen === bar.screen?.name
    LazyLoader { active: root.mine && Busy.sheet === "config" || Busy.beside === root.bar.screen?.name; Panel { t: root.t; bar: root.bar } }
    LazyLoader { active: root.mine && Busy.sheet === "dashboard"; Dashboard { t: root.t; bar: root.bar } }
}
