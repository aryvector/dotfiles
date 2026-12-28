import QtQuick
import "cut.js" as Shapes

// The ground of everything that lies on something: a piece of a sheet, two of its corners cut off.
Cut {
    property real cut: 22
    path: width > 0 && height > 0 ? Shapes.sheet(width, height, cut) : ""
}
