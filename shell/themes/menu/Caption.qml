import QtQuick
import qs.services

// The chosen member in words: emblem and key, its name as large as the box allows, the whole title, the size.
Column {
    id: root
    required property var t
    required property int index
    property var w: null
    property real room              // the height it may take
    property real entry: 1          // 0 to 1 while the screen comes in: the name slides up along its slant

    readonly property var c: t.now
    readonly property string app: Apps.of(w).name
    readonly property var size: w?.lastIpcObject.size

    spacing: 10

    Row {
        spacing: 18
        bottomPadding: -4
        Emblem { t: root.t; w: root.w; on: true; width: 96; height: 96 }
        Slant {
            anchors.verticalCenter: parent.verticalCenter
            width: key.implicitWidth + 52
            height: 80
            Rectangle { anchors.fill: parent; antialiasing: true; color: root.c.acc }
            Slant {
                lean: -parent.lean
                anchors.fill: parent
                Display { id: key; t: root.t; anchors.centerIn: parent; text: "JKLMUIOP"[root.index]; color: root.c.black; font.pixelSize: 60 }
            }
        }
    }
    Item {
        width: root.width
        height: Math.max(60, Math.min(300, root.room - 200, root.width / (0.52 * root.app.length)))
        Slant {
            lean: 0.1405
            x: lean * (height / 2 - 40 * (1 - root.entry))
            y: 40 * (1 - root.entry)
            width: parent.width - lean * height
            height: parent.height
            Display {
                t: root.t
                anchors.fill: parent
                verticalAlignment: Text.AlignVCenter
                fontSizeMode: Text.HorizontalFit
                font.pixelSize: height
                renderType: Text.CurveRendering   // the usual way rounds the corners of letters this large
                text: root.app
                color: root.c.accText
            }
        }
    }
    Text {
        width: parent.width
        height: 34
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
        textFormat: Text.PlainText
        text: Apps.title(root.w)
        color: root.c.fg
        font { family: root.t.fonts.mono; pixelSize: 22 }
    }
    Text {
        height: 34
        verticalAlignment: Text.AlignVCenter
        text: [...(root.size ? [root.size.join(" × ")] : []), ...(root.index ? [] : ["last used"])].join(" · ")
        color: root.c.fg
        font { family: root.t.fonts.mono; pixelSize: 18 }
    }
}
