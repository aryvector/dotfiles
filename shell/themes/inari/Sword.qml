import QtQuick
import QtQuick.Effects

// One of her swords, its tip on the point (x, y), 328 high. `part` of it glows, from the tip up.
Item {
    id: root
    property real part: 0
    transformOrigin: Item.TopLeft
    component Blade: Item {
        id: blade
        property color dark
        property color pale
        Cut { path: "M-13 -218H13L11 -30L-6 0C-12 -20 -13 -40 -13 -60Z"; fill: blade.dark }
        Cut { path: "M4 -218H13L11 -30L-6 0C2 -30 4 -60 4 -90Z"; fill: blade.pale }
    }
    Blade { dark: "#8f8a92"; pale: "#f4eef0" }
    RectangularShadow { visible: root.part > 0.02; x: -12; width: 22; y: -218 * root.part; height: 218 * root.part; color: "#ff2a34"; blur: 20; opacity: 0.7 }
    Item { x: -16; width: 32; y: -218 * root.part; height: 218 * root.part; clip: true; Blade { x: 16; y: parent.height; dark: "#ff2a34"; pale: "#ffb0a0" } }
    Cut { path: "M-26 -228H26L20 -216H-20ZM-12 -322H12L8 -332H-8Z"; fill: "#e8a53c" }
    Cut { path: "M-10 -228L-9 -322H9L10 -228Z"; fill: "#a80f1c" }
    Cut { path: "M-10 -236L9 -254M9 -236L-9 -254M-10 -259L9 -277M9 -259L-9 -277M-10 -282L9 -300M9 -282L-9 -300"; ink: "#14080a"; thick: 4 }
    Cut { path: "M8 -326C34 -314 30 -278 44 -258C24 -270 22 -302 8 -318Z"; fill: "#e0202c" }
}
