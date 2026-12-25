import QtQuick
import qs.services

// The weather: now, the next six hours and the next days, and the town, which can be set here.
Item {
    id: root
    required property var t
    required property var c
    height: 218
    z: town.open ? 1 : 0                 // its list lies over what is below

    function sign(code, night) { return code <= 1 ? night ? "moon" : "sun" : code <= 2 ? "part" : code <= 3 ? "overcast" : code <= 48 ? "fog" : code <= 67 || code >= 80 && code <= 82 ? "rain" : code <= 86 ? "snow" : "thunder" }
    function dark(at) { const sun = Weather.now.daily, one = i => [new Date(sun.sunrise[i]), new Date(sun.sunset[i])]; return ![one(0), one(1)].some(([up, down]) => at >= up && at < down) }

    Item {
        visible: !!Weather.now
        width: parent.width; height: 92
        Sign { id: big; y: 14; size: 64; name: Weather.now ? root.sign(Weather.now.current.weather_code, root.dark(new Date())) : "cloud"; ink: root.c.fg; ground: root.c.bg }
        Figure { id: warm; t: root.t; x: 84; y: 6; text: Weather.now ? Math.round(Weather.now.current.temperature_2m) + "°" : ""; color: root.c.fg }
        Mono { t: root.t; anchors { left: warm.right; leftMargin: 18 } y: 52; width: parent.width - x; text: Weather.feels ? "feels like " + Weather.feels : ""; color: root.c.muted; font.pixelSize: 15 }
        TapHandler { onTapped: town.open = true }
    }
    Mono { t: root.t; y: 94; width: parent.width; visible: text; color: root.c.muted; font.pixelSize: 15; text: Weather.now ? Weather.text.replace(/^\S+ /, "") : Weather.place ? "no answer from open-meteo yet" : "" }
    Row {
        id: row
        readonly property var cells: Weather.now ? [...Weather.hours.map((one, i) => Object.assign({ night: root.dark(new Date(Date.now() + (i + 1) * 3600000)) }, one)), ...Weather.days] : []
        y: 126
        Repeater {
            model: row.cells
            Item {
                id: cell
                required property var modelData
                required property int index
                width: root.width / Math.max(1, row.cells.length); height: 90
                Rectangle { visible: cell.index === Weather.hours.length; x: -1; y: 4; width: 2; height: 78; color: root.c.fg }
                Mono { t: root.t; anchors.horizontalCenter: parent.horizontalCenter; text: cell.modelData.at; color: root.c.muted; font.pixelSize: 15 }
                Sign { anchors.horizontalCenter: parent.horizontalCenter; y: 25; size: 32; name: root.sign(cell.modelData.code, cell.modelData.night ?? false); ink: root.c.fg; ground: root.c.bg }
                Mono { t: root.t; anchors.horizontalCenter: parent.horizontalCenter; y: 64; text: cell.modelData.warm; color: root.c.fg; font.bold: true }
            }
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
