import QtQuick
import qs.core

// Her head, cut in two by the blade: the sign of the bar. `high` pixels high, the glow around it included.
Item {
    id: root
    property real high: 138
    width: picture.implicitWidth / Math.max(1, picture.implicitHeight) * high; height: high
    Image { id: picture; anchors.fill: parent; mipmap: true; source: Themes.pictures + "inari/pieces/crest.png" }
}
