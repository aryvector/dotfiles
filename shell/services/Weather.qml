pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The weather from Open-Meteo, for a place rounded to about 11 km. Without a place, set with `aryshell weather <town>`, nothing is ever asked.
Singleton {
    id: root
    readonly property var place: /^(-?\d+(?:\.\d)?) (-?\d+(?:\.\d)?)$/.exec(file.text().trim())
    property var now: null
    property real at: 0
    readonly property string text: {
        if (!now) return "";
        const sun = [["sunrise", now.daily.sunrise[0]], ["sunset", now.daily.sunset[0]], ["sunrise", now.daily.sunrise[1]]].find(s => new Date(s[1]) > clock.date);
        return `${Math.round(now.current.temperature_2m)}° ${name(now.current.weather_code)} · wind ${Math.round(now.current.wind_speed_10m)} km/h` + (sun ? ` · ${sun[0]} ${sun[1].slice(11)}` : "");
    }

    // What more it tells: "" and [] when an answer is without it.
    readonly property string feels: isNaN(now?.current.apparent_temperature ?? NaN) ? "" : Math.round(now.current.apparent_temperature) + "°"
    // The next six hours: [{ at: "15", warm: "4°", code, name }]
    readonly property var hours: {
        const all = now?.hourly, first = all?.time?.findIndex(time => new Date(time) > clock.date) ?? -1;
        return first < 0 || !all.temperature_2m || !all.weather_code ? [] : all.time.slice(first, first + 6).map((time, i) => say(time.slice(11, 13), all.temperature_2m[first + i], all.weather_code[first + i]));
    }
    // The days after today: [{ at: "thu", warm: "6°", code, name }]
    readonly property var days: {
        const all = now?.daily;
        return !all?.time || !all.temperature_2m_max || !all.weather_code ? [] : all.time.slice(1).map((day, i) => say(Qt.locale("en_US").toString(new Date(day + "T12:00"), "ddd").toLowerCase(), all.temperature_2m_max[i + 1], all.weather_code[i + 1]));
    }
    function say(at, warm, code) { return { at, warm: Math.round(warm) + "°", code, name: name(code) } }

    // The WMO codes Open-Meteo uses.
    function name(code) {
        return [[0, "clear"], [1, "mostly clear"], [2, "partly cloudy"], [3, "overcast"], [48, "fog"], [57, "drizzle"], [67, "rain"],
                [77, "snow"], [82, "showers"], [86, "snow showers"], [99, "thunder"]].find(row => code <= row[0])?.[1] ?? "";
    }

    onPlaceChanged: { now = null; at = 0; if (tick.running) tick.restart() }

    FileView {
        id: file
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/aryshell/place"
        blockLoading: true
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
    }
    SystemClock { id: clock; precision: SystemClock.Minutes; enabled: tick.running }
    // Every half hour while the desktop shows; after a failure again a minute later.
    Timer {
        id: tick
        interval: 60000
        repeat: true
        triggeredOnStart: true
        running: root.place && (Windows.bare.length > 0 || Busy.looking || Command.open)
        onTriggered: {
            const age = Date.now() - root.at;
            if (age > 3 * 3600000) root.now = null;
            if (age > 30 * 60000) ask.running = true;
        }
    }
    Process {
        id: ask
        command: ["curl", "-q", "-fsS", "-m", "20", "-A", "weather", "https://api.open-meteo.com/v1/forecast?latitude=" + root.place?.[1] + "&longitude=" + root.place?.[2]
            + "&current=temperature_2m,apparent_temperature,weather_code,wind_speed_10m&hourly=temperature_2m,weather_code&daily=sunrise,sunset,weather_code,temperature_2m_max&forecast_days=3&timezone=auto"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (!text) return;
                const got = JSON.parse(text);
                if (!got.current || !got.daily || !root.place) return;
                root.now = got;
                root.at = Date.now();
            }
        }
    }
}
