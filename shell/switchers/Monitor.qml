import QtQuick

// A monitor of the control room: a picture, and under it what it shows. Chartreuse is on air, off-white comes next.
Item {
    id: root
    property bool live
    property string tag: live ? "on air" : "next"
    property string title
    property string aside
    property string says
    property url source
    property color ground: "#000000"
    property bool whole                 // all of the picture, not what fills the screen
    default property alias over: picture.data
    height: width * 9 / 16 + 44
    Rectangle { anchors { fill: parent; margins: -4 } color: root.live ? "#c6ff00" : "#e8e6df" }
    Rectangle {
        id: picture
        width: parent.width; height: width * 9 / 16
        color: root.ground
        clip: true
        Image { anchors.fill: parent; source: root.source; sourceSize.width: 1280; fillMode: root.whole ? Image.PreserveAspectFit : Image.PreserveAspectCrop; asynchronous: true; cache: false }
    }
    Rectangle {
        anchors { left: parent.left; right: parent.right; top: picture.bottom; bottom: parent.bottom }
        color: "#151515"
        Row {
            x: 14; height: parent.height
            spacing: 14
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: sort.width + 16; height: 24
                color: root.live ? "#c6ff00" : "#e8e6df"
                Mono { id: sort; anchors.centerIn: parent; text: root.tag; color: "#0e0e0e"; font.bold: true }
            }
            Mono { id: title; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, root.width / 2); elide: Text.ElideRight; text: root.title; color: "#e8e6df"; font { pixelSize: 18; bold: true } }
            Mono { anchors.verticalCenter: parent.verticalCenter; text: root.aside }
        }
        Mono { anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } text: root.says; font.pixelSize: 14 }
    }
}
