import QtQuick
import Quickshell
import qs.services
import "sky.js" as Sky

// The day, drawn: its number as large as a headline, the weather as a halftone picture beside the temperature, and the five
// days to come below, each with the same picture in small. 1400 x 440 units.
Item {
    id: root
    required property var s
    required property date date
    property string up                // how long the machine runs
    signal updates                    // the owner wants to see them
    readonly property var now: Weather.now?.current ?? null
    readonly property var sun: /(sunrise|sunset) (.+)$/.exec(Weather.text)
    readonly property bool night: {
        const day = Weather.now?.daily;
        return !!day && (date < new Date(day.sunrise[0]) || date > new Date(day.sunset[0]));
    }
    function word(format) { return Qt.locale("en_US").toString(date, format).toLowerCase() }

    component Large: Text { color: root.s.fg; textFormat: Text.PlainText; font.family: root.s.serif; renderType: Text.CurveRendering }

    // ---- which day
    Large { id: number; x: -8; y: 158 - baselineOffset; font { pixelSize: 210; letterSpacing: -4 } text: root.date.getDate() }
    Large { id: weekday; x: number.x + number.implicitWidth + 26; y: 66 - baselineOffset; font.pixelSize: 58; text: root.word("dddd") }
    Large { x: weekday.x; y: 122 - baselineOffset; color: root.s.muted; font.pixelSize: 58; text: root.word("MMMM") }
    Row {
        x: weekday.x + 2; y: 142
        Mono { s: root.s; color: root.s.muted; text: "up " + root.up + (Updates.state === "known" ? " · " : "") }
        Mono {
            visible: Updates.state === "known"
            s: root.s
            color: Updates.list.length ? root.s.accText : root.s.muted
            font.underline: over.containsMouse
            text: !Updates.list.length ? "up to date" : Updates.list.length + (Updates.list.length === 1 ? " update" : " updates")
            MouseArea { id: over; anchors { fill: parent; margins: -10 } enabled: Updates.list.length > 0; hoverEnabled: enabled; cursorShape: Qt.PointingHandCursor; onClicked: root.updates() }
        }
    }

    // ---- the weather now
    Sky { x: 640; s: root.s; grid: 13; rows: root.now ? Sky.PICTURES[Sky.kind(root.now.weather_code, root.night)] : Sky.GRID.concat(Sky.GRID).map(row => row + row) }
    Large { visible: !!root.now; x: 1064; width: 336; y: 132 - baselineOffset; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 100; font { pixelSize: 150; letterSpacing: -3; features: { "lnum": 1 } } text: root.now ? Math.round(root.now.temperature_2m) + "°" : "" }
    Large { x: 1070; y: 184 - baselineOffset; color: root.now ? root.s.fg : root.s.muted; font.pixelSize: 46; text: root.now ? Weather.name(root.now.weather_code) : Weather.place ? "no answer yet" : "no weather yet" }
    Mono { visible: !!root.now; x: 1070; y: 206; s: root.s; color: root.s.muted; font.pixelSize: 17; text: root.now ? [`wind ${Math.round(root.now.wind_speed_10m)} km/h`, Weather.feels && "feels " + Weather.feels].filter(part => part).join(" · ") : "" }
    TextMetrics { id: name; font { family: root.s.mono; pixelSize: 17 } text: Weather.town || "set a town" }
    Town {
        id: town
        x: 1070; y: 230
        width: open ? 330 : Math.min(Math.ceil(name.advanceWidth) + 2, root.sun ? 160 : 330)
        t: root.s.theme
        size: 17
        ink: Weather.place ? root.s.fg : root.s.accText
    }
    Mono { visible: !!root.sun && !town.open; x: town.x + town.width + 8; y: 230; height: town.height; verticalAlignment: Text.AlignVCenter; s: root.s; color: root.s.muted; font.pixelSize: 17; text: root.sun ? `· sun ${root.sun[1] === "sunrise" ? "from" : "until"} ${root.sun[2]}` : "" }

    // ---- the days to come
    Dash { y: 304; width: parent.width; ink: root.s.muted }
    Repeater {
        model: 5
        Item {
            id: day
            required property int index
            readonly property var told: Weather.days[index] ?? null
            readonly property date date: { const d = new Date(root.date); d.setDate(d.getDate() + 1 + index); return d }
            x: index * 280; y: 336
            Sky { s: root.s; rows: day.told ? Sky.small(Sky.PICTURES[Sky.kind(day.told.code, false)]) : Sky.GRID }
            Mono { x: 106; y: -8; s: root.s; color: root.s.muted; text: Settings.date(day.date, "ddd d").toLowerCase() }
            Large { id: warm; x: 104; y: 48 - baselineOffset; color: day.told ? root.s.fg : root.s.muted; font.pixelSize: 40; text: day.told?.warm ?? "–" }
            Large { x: warm.x + warm.implicitWidth + 14; y: 48 - baselineOffset; color: root.s.muted; font.pixelSize: 24; text: day.told?.cold ?? "" }
            Mono { x: 106; y: 56; s: root.s; color: root.s.muted; text: day.told?.name ?? "" }
        }
    }
}
