import QtQuick
import qs.services

// One switch of services/Switches.qml as a line: what it is, and how it stands.
Line {
    required property var one
    name: one.label.toLowerCase()
    detail: Switches.pressed === one ? "…" : one.detail
    on: one.on
    onClicked: Switches.press(one.name)
}
