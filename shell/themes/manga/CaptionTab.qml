import QtQuick
import qs.services

// The note pinned over a panel: the app and its title, and as its pin the letter that brings you there from Super+Tab. It hangs a
// little crooked, less the longer it is, so that the window and the bar leave its words whole.
Rectangle {
    id: root
    required property var s
    required property var w
    property string letter
    property bool front: false
    property real most: 600        // no wider than this
    width: name.x + name.width + (title.text ? title.width + 12 : 0) + 16
    height: 31
    antialiasing: true
    transformOrigin: Item.Left
    rotation: (letter.charCodeAt(0) % 2 ? -1 : 1) * Math.min(1, 200 / width)
    color: front ? s.acc : s.sheet
    border { width: 3; color: "#0a0a0a" }

    Rectangle {
        id: pin
        x: 8; anchors.verticalCenter: parent.verticalCenter
        width: root.letter ? 23 : 13; height: width; radius: width / 2
        antialiasing: true
        color: "#0a0a0a"
        Mono { anchors.centerIn: parent; s: root.s; color: root.front ? root.s.acc : root.s.white; font { pixelSize: 15; bold: true } text: root.letter }
    }
    Text {
        id: name
        x: pin.x + pin.width + 9
        width: Math.min(implicitWidth, root.most - x - 16)
        anchors.verticalCenter: parent.verticalCenter
        textFormat: Text.PlainText
        elide: Text.ElideRight
        renderType: Text.CurveRendering
        color: "#0a0a0a"
        font { family: root.s.hand; pixelSize: 21 }
        text: Apps.of(root.w).name.toLowerCase()
    }
    Mono {
        id: title
        x: name.x + name.width + 12
        width: Math.min(implicitWidth, Math.max(0, root.most - x - 16))
        anchors.verticalCenter: parent.verticalCenter
        s: root.s
        renderType: Text.CurveRendering
        color: "#0a0a0a"
        font { pixelSize: 15; bold: true }
        text: { const said = root.w.title.replace(/\s+/g, " ").trim(); return said.toLowerCase() === name.text ? "" : said }
    }
}
