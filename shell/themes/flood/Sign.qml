import QtQuick
import "signs.js" as Signs

// A small sign, `size` pixels wide and high.
Item {
    id: root
    property string name
    property color ink
    property int size: 28
    property real thick: 2.4
    implicitWidth: size; implicitHeight: size
    width: size; height: size
    Cut { width: 24; height: 24; scale: root.size / 24; transformOrigin: Item.TopLeft; path: Signs.all[root.name] ?? ""; ink: root.ink; thick: root.thick }
}
