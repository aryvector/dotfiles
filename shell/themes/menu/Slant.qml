import QtQuick

// The one lean of this theme: a horizontal shear about the centre, the same as CSS skewX(-12deg).
// A negative factor stands content upright again inside a leaning parent.
Item {
    property real lean: 0.2126
    transform: Matrix4x4 { matrix: Qt.matrix4x4(1, -lean, 0, lean * height / 2, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) }
}
