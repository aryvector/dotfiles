import QtQuick
import QtQuick.Shapes

// The wall of the room: large soft shapes. At night one lamp is on, below the edge, and there are stars of felt.
Item {
    id: root
    required property var c
    property bool light: true
    property real unit: height / 1440
    // Where a star is, how large and how far turned.
    property var stars: [[0.462, 0.10, 34, -10], [0.985, 0.13, 26, 14], [0.735, 0.415, 24, 8], [0.965, 0.40, 36, -14], [0.79, 0.79, 20, 12], [0.03, 0.19, 30, 10], [0.02, 0.60, 22, -8]]
    Rectangle { anchors.fill: parent; color: root.c.bg }
    Shape {
        width: 2560; height: 1440
        transform: Scale { xScale: root.width / 2560; yScale: root.height / 1440 }
        component Wave: ShapePath { strokeColor: "transparent" }
        Wave { fillColor: root.c.wave1; PathSvg { path: "M1000 0C1240 180 1500 60 1760 220s420 90 800 40V0z" } }
        Wave { fillColor: root.c.wave2; PathSvg { path: "M1400 1440C1500 1180 1800 1260 1960 1060S2300 860 2560 700V1440z" } }
        Wave { fillColor: root.c.wave3; PathSvg { path: "M1700 1440c120-160 330-90 470-200s220-160 390-190v390z" } }
        Wave { fillColor: root.c.wave2; PathSvg { path: "M0 760C120 800 220 980 300 1440H0z" } }
    }
    Loader {
        active: !root.light
        anchors.fill: parent
        sourceComponent: Item {
            Shape {
                anchors.fill: parent
                ShapePath {
                    strokeColor: "transparent"
                    fillGradient: RadialGradient {
                        centerX: 0.9 * root.width; centerY: root.height; focalX: centerX; focalY: centerY; centerRadius: 0.62 * root.width
                        GradientStop { position: 0; color: "#c8b0583e" } GradientStop { position: 0.4; color: "#4ca85a5a" } GradientStop { position: 1; color: "#00a85a5a" }
                    }
                    PathRectangle { width: root.width; height: root.height }
                }
            }
            Repeater {
                model: root.stars
                Shape {
                    required property var modelData
                    x: modelData[0] * root.width; y: modelData[1] * root.height
                    width: 40; height: 40
                    scale: modelData[2] / 40 * root.unit; rotation: modelData[3]
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath { strokeColor: root.c.line; strokeWidth: 5; joinStyle: ShapePath.RoundJoin; fillColor: "#ffd89a"; PathSvg { path: "M20 3Q24 13 37 15Q29 23 31 36Q20 30 9 36Q11 23 3 15Q16 13 20 3z" } }
                }
            }
        }
    }
}
