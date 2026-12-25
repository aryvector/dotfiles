import QtQuick
import qs.services
import "Words.js" as Words

// The weather: a blue sticker with a face. A `full` one, on the dashboard, has the town to set, the next hours and the next days.
Item {
    id: wx
    required property var t
    required property var c
    required property date time
    property bool full: false
    width: 270; height: full ? 408 : 340
    readonly property var now: Weather.now?.current ?? null
    readonly property bool night: { const day = Weather.now?.daily, h = time; return !!day && (h < new Date(day.sunrise[0]) || h > new Date(day.sunset[0])) }
    Rectangle { x: 11; y: 11; width: parent.width; height: parent.height; radius: 18; color: wx.c.shade }
    Rectangle { anchors { fill: parent; margins: -3 } radius: 21; color: wx.c.edge }
    Rectangle { anchors.fill: parent; radius: 18; color: wx.c.blue; border { width: 3; color: wx.c.ink } }
    Image { x: wx.full ? 14 : 21; y: wx.full ? 52 : 22; width: wx.full ? 122 : 150; height: wx.full ? 85 : 104; source: wx.t.dir + "weather/" + (wx.now ? Words.sky(wx.now.weather_code, wx.night) : "asleep") + ".svg"; sourceSize: Qt.size(200, 139) }
    component Fact: Mono { t: wx.t; x: 27; width: 222; color: wx.c.ink }
    Fact { x: wx.full ? 140 : 27; y: wx.full ? 54 : 126; visible: wx.now; text: wx.now ? Math.round(wx.now.temperature_2m) + "°" : ""; font { pixelSize: wx.full ? 64 : 92; bold: true; letterSpacing: -2.8 } lineHeight: wx.full ? 80 : 92; lineHeightMode: Text.FixedHeight }
    Fact { y: wx.full ? 142 : wx.now ? 230 : 170; text: wx.now ? Weather.name(wx.now.weather_code) : Weather.place ? "no word yet" : "no town set"; font { pixelSize: 20; bold: true } }
    Fact {
        y: wx.full ? 170 : wx.now ? 260 : 204
        wrapMode: Text.Wrap; maximumLineCount: 3
        // "4° clear · wind 12 km/h · sunset 16:12": the first is above in large type.
        text: wx.now ? [[Weather.feels && "feels " + Weather.feels, Weather.text.split(" · ")[1]].filter(part => part).join(" · "), ...Weather.text.split(" · ").slice(2)].join("\n") : Weather.place ? "asks again soon" : wx.full ? "name one up there" : "name one on\nthe dashboard"
        font.pixelSize: 15
    }
    // ---- what comes
    component Small: Mono { t: wx.t; width: parent.width; horizontalAlignment: Text.AlignHCenter; color: wx.c.ink; font.pixelSize: 14 }
    Dashes { visible: hours.visible; x: 20; y: 218; width: 230; color: wx.c.ink }
    Row {
        id: hours
        visible: wx.full && Weather.hours.length > 0
        x: 16; y: 228
        Repeater {
            model: wx.full ? Weather.hours : []
            Item { id: hour; required property var modelData; width: 39; height: 44; Small { text: hour.modelData.at } Small { y: 20; text: hour.modelData.warm; font { pixelSize: 16; bold: true } } }
        }
    }
    Dashes { visible: hours.visible && days.visible; x: 20; y: 280; width: 230; color: wx.c.ink }
    Row {
        id: days
        readonly property var list: Weather.days.slice(0, 5)
        visible: wx.full && list.length > 0
        x: 16; y: 290
        Repeater {
            model: wx.full ? days.list : []
            Item {
                id: day
                required property var modelData
                width: 238 / days.list.length; height: 104
                Small { text: day.modelData.at }
                Image { y: 20; anchors.horizontalCenter: parent.horizontalCenter; width: 46; height: 32; source: wx.t.dir + "weather/" + Words.sky(day.modelData.code, false) + ".svg"; sourceSize: Qt.size(92, 64) }
                Small { y: 56; text: day.modelData.warm; font { pixelSize: 17; bold: true } }
                Small { y: 80; text: day.modelData.cold ?? "" }
            }
        }
    }
    Town { id: town; visible: wx.full; t: wx.t; x: 20; y: 12; width: open ? 400 : 232; size: 17; ink: open ? wx.fg : wx.c.ink; accent: open ? wx.accent : wx.c.ink }
    readonly property color fg: c.fg
    readonly property color accent: c.accText
    readonly property bool naming: town.open
    TapHandler { enabled: wx.full; onTapped: town.open = true }
}
