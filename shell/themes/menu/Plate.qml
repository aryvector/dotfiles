import QtQuick

// The leaning frame of everything that appears over the desktop, with the flat blue block behind it.
Slant {
    required property var t
    property color edge: t.now.fg
    Rectangle { x: -12; y: 12; width: parent.width; height: parent.height; antialiasing: true; color: parent.t.now.deep }
    Rectangle { anchors.fill: parent; antialiasing: true; color: parent.t.now.bg; border { width: 3; color: parent.edge } }
}
