import QtQuick
import QtQuick.Effects
import qs.core

// Somebody's picture, see wallpapers/others/README.md. A picture called "…-dark" has a partner "…-light". Its ground becomes
// the page: black lets the page through, and white takes its colour.
Item {
    id: root
    required property color ground
    property real shift: 0             // to the right
    property real scan: 2560           // how wide the picture is read
    readonly property alias status: picture.status

    Image {
        id: picture
        readonly property string dark: Look.picture("obi")
        source: Look.light ? dark.replace(/-dark(\.\w+)$/, "-light$1") : dark
        asynchronous: true
        cache: false
        visible: false
        width: parent.width; height: parent.height
        sourceSize.width: root.scan === 2560 ? 0 : root.scan
        fillMode: Image.PreserveAspectCrop
    }
    Item {
        anchors.fill: parent
        visible: picture.status === Image.Ready
        clip: true
        Rectangle { anchors.fill: parent; color: "white"; visible: !Look.light }
        // On paper in two steps: the grain of the scan goes to white first, then white takes the colour of the page.
        MultiEffect {
            id: clean
            visible: false
            source: picture
            width: parent.width; height: parent.height
            brightness: 0.07
            contrast: 0.06
            layer.enabled: Look.light
        }
        MultiEffect {
            source: Look.light ? clean : picture
            x: root.shift
            width: parent.width; height: parent.height
            opacity: Look.light ? 1 : 0.945
            colorization: Look.light ? 1 : 0
            colorizationColor: root.ground
        }
    }
}
