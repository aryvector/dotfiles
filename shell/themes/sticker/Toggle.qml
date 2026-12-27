import QtQuick
import qs.core

// A switch is a sticker. The one that is off is not on its sheet: there is only the place it has left. A click on the words, or the
// right button, opens the list behind it.
Item {
    id: root
    required property var t
    required property var c
    required property var one           // one of Switches.here
    property bool opens: false         // there is a list behind it
    signal clicked
    signal more
    readonly property string slap: ({ ethernet: "cable" })[one.name] ?? one.name
    width: 175; height: 196
    Slap { t: root.t; light: Look.light; name: root.slap; off: !root.one.on; anchors.horizontalCenter: parent.horizontalCenter; y: 1; width: 128; rotation: root.one.on ? ({ wifi: -6, bluetooth: 5, vpn: -4, light: 7, night: -5, awake: 4 })[root.slap] ?? 3 : 0; scale: over.containsMouse ? 1.06 : 1 }
    Txt { t: root.t; y: 130; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: root.one.label; color: root.c.fg; font { pixelSize: 21; weight: Font.ExtraBold } }
    Txt { t: root.t; x: 6; y: 156; width: parent.width - 12; horizontalAlignment: Text.AlignHCenter; text: root.one.detail; color: words.containsMouse ? root.c.fg : root.c.muted; font { pixelSize: 18; underline: words.containsMouse } }
    MouseArea { id: over; width: parent.width; height: 130; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: event => event.button === Qt.RightButton && root.opens ? root.more() : root.clicked() }
    MouseArea { id: words; y: 130; width: parent.width; height: 56; hoverEnabled: root.opens; onClicked: root.opens ? root.more() : root.clicked() }
}
