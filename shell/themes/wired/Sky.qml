import QtQuick
import qs.services

// The weather: now, the rain of the next twelve hours, the next days, and the town, which can be set here.
Item {
    id: root
    required property var t
    required property var c
    height: 280
    z: town.open ? 1 : 0                 // its list lies over what is below

    function sign(code, night) { return code <= 1 ? night ? "moon" : "sun" : code <= 2 ? "part" : code <= 3 ? "overcast" : code <= 48 ? "fog" : code <= 67 || code >= 80 && code <= 82 ? "rain" : code <= 86 ? "snow" : "thunder" }
    function dark(at) { const sun = Weather.now.daily, one = i => [new Date(sun.sunrise[i]), new Date(sun.sunset[i])]; return ![one(0), one(1)].some(([up, down]) => at >= up && at < down) }

    Item {
        visible: !!Weather.now
        width: parent.width; height: 92
        Sign { id: big; y: 12; size: 72; name: Weather.now ? root.sign(Weather.now.current.weather_code, root.dark(new Date())) : "cloud"; ink: root.c.fg; }
        Figure { id: warm; t: root.t; x: 92; y: 6; text: Weather.now ? Math.round(Weather.now.current.temperature_2m) + "°" : ""; color: root.c.fg }
        Mono { t: root.t; anchors { left: warm.right; leftMargin: 18 } y: 52; width: parent.width - x; text: Weather.feels ? "feels like " + Weather.feels : ""; color: root.c.muted; font.pixelSize: 14 }
        TapHandler { onTapped: town.open = true }
    }
    Mono { t: root.t; y: 94; width: parent.width; visible: text; color: root.c.muted; font.pixelSize: 14; text: Weather.now ? Weather.text.replace(/^\S+ /, "") : Weather.place ? "no answer from open-meteo yet" : "" }
    // Twelve hours on a wire: drops hang where it rains, one for every millimetre and a half.
    Dashes { visible: Weather.rain.length > 0; y: 128; width: parent.width; height: 1; color: root.c.muted }
    Repeater {
        model: Weather.rain.length
        Item {
            id: hour
            required property int index
            readonly property var one: Weather.rain[index] ?? ({ at: "", rain: 0 })
            x: Math.round(index * root.width / 12); y: 128
            width: root.width / 12; height: 72
            Repeater {
                model: hour.one.rain >= 0.1 ? Math.min(4, 1 + Math.floor(hour.one.rain / 1.5)) : 0
                Rectangle { required property int index; x: Math.round(hour.width / 2) - 5; y: 4 + 11 * index; width: 10; height: 8; color: root.c.tone }
            }
            Rectangle { visible: hour.one.rain < 0.1; x: Math.round(hour.width / 2) - 1; width: 2; height: 6; color: root.c.muted }
            Mono { t: root.t; anchors.horizontalCenter: parent.horizontalCenter; y: 50; text: hour.one.at; color: hour.one.rain >= 0.1 ? root.c.fg : root.c.muted; font.pixelSize: 14 }
        }
    }
    Mono { t: root.t; visible: Weather.rain.length > 0; y: 206; width: parent.width; text: Weather.rainWords || "no rain in sight"; color: Weather.rainWords ? root.c.acc : root.c.fg }
    Repeater {
        model: Math.min(3, Weather.days.length)
        Item {
            id: then
            required property int index
            readonly property var one: Weather.days[index] ?? Weather.days[0]
            x: Math.round(index * root.width / 3); y: 238
            width: root.width / 3; height: 40
            Mono { t: root.t; anchors.verticalCenter: parent.verticalCenter; text: then.one.at; color: root.c.muted; font.pixelSize: 14 }
            Sign { x: 36; y: 2; size: 36; name: root.sign(then.one.code, false); ink: root.c.fg }
            Mono { t: root.t; x: 82; anchors.verticalCenter: parent.verticalCenter; text: then.one.warm; color: root.c.fg; font.bold: true }
        }
    }
    Town {
        id: town
        t: root.t
        x: open || !Weather.now ? 0 : warm.x + warm.width + 18
        y: Weather.now ? 6 : 34
        width: parent.width - x; size: 18
        ink: root.c.fg; faint: root.c.muted; ground: root.c.bg; accent: root.c.acc
        field: !Weather.town
    }
}
