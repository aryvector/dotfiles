import QtQuick
import qs.services

// The rows of "shortcuts" in the settings: a heading where a new group begins.
QtObject {
    id: root
    readonly property bool wanted: Settings.open && Settings.section === "shortcuts"
    onWantedChanged: if (wanted) Binds.refresh()
    readonly property var rows: [].concat(...Binds.list.map((bind, i) => [
        ...(bind.group && bind.group !== Binds.list[i - 1]?.group ? [{ id: "group " + bind.group, name: bind.group, kind: "head" }] : []),
        { id: i + bind.keys, name: bind.what, note: "", kind: "line", value: bind.keys }]))
}
