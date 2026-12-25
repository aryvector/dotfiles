import QtQuick
import qs.services

Rectangle {
    required property var t
    property var bar
    color: t.dark.card
    Text { x: 24; anchors.verticalCenter: parent.verticalCenter; text: t.name + "  " + (Windows.active?.title ?? ""); color: t.dark.fg; font { family: t.fonts.mono; pixelSize: 20 } }
}
