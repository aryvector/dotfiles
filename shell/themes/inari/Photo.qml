import QtQuick
import QtQuick.Shapes

// A picture in a shape of cut.js, as large as this is. The middle of it is shown.
Shape {
    id: root
    property string path
    property alias source: picture.source
    property alias status: picture.status
    property alias fill: picture.fillMode
    property alias cache: picture.cache
    visible: status === Image.Ready
    preferredRendererType: Shape.CurveRenderer
    ShapePath {
        strokeColor: "transparent"; strokeWidth: -1
        fillItem: picture
        PathSvg { path: root.visible ? root.path : "" }
    }
    Image {
        id: picture
        visible: false
        layer.enabled: true
        width: root.width; height: root.height
        sourceSize: Qt.size(2 * width, 2 * height)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }
}
