import QtQuick
import Quickshell
import qs.core
import qs.services
import "signs.js" as Signs

// The hour in round figures as high as her head: one row by day, hour over minutes by night. Every figure is a picture.
Item {
    id: root
    required property var t
    readonly property int air: Look.light ? 24 : 46         // around each picture
    // Between two figures. By day wide ones move together, so that the last is not hidden behind her.
    readonly property int step: !Look.light ? 22 : Math.max(-8, Math.min(16, Math.floor((590 - Signs.wide([...hour, "dots", ...minute], true)) / 4)))
    readonly property string hour: Settings.hour(clock.date)
    readonly property string minute: Qt.formatTime(clock.date, "mm")
    // [figure, x, y] in the pixels of the pictures
    readonly property var figures: Look.light ? Signs.put([...hour, "dots", ...minute], true, step, 0) : [...Signs.put([...hour], false, step, 0), ...Signs.put([...minute], false, step, 200)]
    implicitWidth: Look.light ? 1240 : 760
    implicitHeight: Look.light ? 420 : 810
    transformOrigin: Item.TopLeft
    Repeater {
        model: root.figures
        Art { required property var modelData; name: "hour-" + modelData[0]; paper: true; x: 2 * (modelData[1] - root.air); y: 2 * (modelData[2] - root.air) }
    }
    Hand { visible: text !== ""; x: Look.light ? 8 : 12; y: Look.light ? 400 : 780; size: 32; text: Settings.half(clock.date); color: Look.light ? root.t.dark.ink : root.t.dark.fg; style: Text.Outline; styleColor: Look.light ? root.t.light.paper : root.t.dark.ink }
    SystemClock { id: clock; precision: SystemClock.Minutes }
}
