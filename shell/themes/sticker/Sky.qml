import QtQuick
import qs.services
import "Words.js" as Words

// The weather: a blue sticker with a face.
Item {
    id: wx
    required property var t
    required property var c
    required property date time
    width: 270; height: 340
    readonly property var now: Weather.now?.current ?? null
    readonly property bool night: { const day = Weather.now?.daily, h = time; return !!day && (h < new Date(day.sunrise[0]) || h > new Date(day.sunset[0])) }
    Rectangle { x: 11; y: 11; width: parent.width; height: parent.height; radius: 18; color: wx.c.shade }
    Rectangle { anchors { fill: parent; margins: -3 } radius: 21; color: wx.c.edge }
    Rectangle { anchors.fill: parent; radius: 18; color: wx.c.blue; border { width: 3; color: wx.c.ink } }
    Image { x: 21; y: 22; width: 150; height: 104; source: wx.t.dir + "weather/" + (wx.now ? Words.sky(wx.now.weather_code, wx.night) : "asleep") + ".svg"; sourceSize: Qt.size(200, 139) }
    component Fact: Mono { t: wx.t; x: 27; width: 222; color: wx.c.ink }
    Fact { y: 126; visible: wx.now; text: wx.now ? Math.round(wx.now.temperature_2m) + "°" : ""; font { pixelSize: 92; bold: true; letterSpacing: -2.8 } lineHeight: 92; lineHeightMode: Text.FixedHeight }
    Fact { y: wx.now ? 230 : 170; text: wx.now ? Weather.name(wx.now.weather_code) : Weather.place ? "no word yet" : "no town set"; font { pixelSize: 20; bold: true } }
    Fact {
        y: wx.now ? 260 : 204
        wrapMode: Text.Wrap; maximumLineCount: 3
        // "4° clear · wind 12 km/h · sunset 16:12": the first is above in large type.
        text: wx.now ? [[Weather.feels && "feels " + Weather.feels, Weather.text.split(" · ")[1]].filter(part => part).join(" · "), ...Weather.text.split(" · ").slice(2)].join("\n") : Weather.place ? "asks again soon" : "set it with\naryshell weather\n<town>"
        font.pixelSize: 15
    }
}
