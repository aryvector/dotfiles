import QtQuick
import "cut.js" as Shapes

// Paper cut by hand: the ground of everything that lies on something. Its edges go astray by `off` pixels.
Cut {
    property int seed: 1
    property real off: 1.6
    property bool keep: false        // never smaller than it should be
    path: width > 0 && height > 0 ? Shapes.sheet(width, height, off, seed, keep) : ""
}
