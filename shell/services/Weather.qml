pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The weather from Open-Meteo, for a place rounded to about 11 km. Without a place nothing is ever asked. It is set here, by
// Town.qml, or with `aryshell weather <town>`: the file holds the place and, on a second line, the name of the town.
Singleton {
    id: root
    readonly property var kept: file.text().trim().split("\n")
    readonly property var place: /^(-?\d+(?:\.\d)?) (-?\d+(?:\.\d)?)$/.exec(kept[0])
    // "" without a place. A file from before the name was kept has only the numbers.
    readonly property string town: !place ? "" : Notifs.clean(kept[1] ?? "", 40) || `${place[1]}, ${place[2]}`
    property var now: null
    property real at: 0
    readonly property string text: {
        if (!now) return "";
        const sun = [["sunrise", now.daily.sunrise[0]], ["sunset", now.daily.sunset[0]], ["sunrise", now.daily.sunrise[1]]].find(s => new Date(s[1]) > clock.date);
        return `${Math.round(now.current.temperature_2m)}° ${name(now.current.weather_code)} · wind ${Math.round(now.current.wind_speed_10m)} km/h` + (sun ? ` · ${sun[0]} ${Settings.time(new Date(sun[1]))}` : "");
    }

    // What more it tells: "" and [] when an answer is without it.
    readonly property string feels: isNaN(now?.current.apparent_temperature ?? NaN) ? "" : Math.round(now.current.apparent_temperature) + "°"
    // The next six hours: [{ at: "15" or "3pm", warm: "4°", code, name }]
    readonly property var hours: {
        const all = now?.hourly, first = all?.time?.findIndex(time => new Date(time) > clock.date) ?? -1;
        return first < 0 || !all.temperature_2m || !all.weather_code ? [] : all.time.slice(first, first + 6).map((time, i) => say(Settings.hour(new Date(time)) + Settings.half(new Date(time)), all.temperature_2m[first + i], all.weather_code[first + i]));
    }
    // What one hour is like, for a day drawn as a line: { warm: "4°", code, name, rain (mm) }, null where nothing is known.
    readonly property var known: new Map((now?.hourly?.time ?? []).map((time, i) => [new Date(time).getTime(), i]))
    function hourOf(date) {
        const all = now?.hourly, i = known.get(new Date(date).setMinutes(0, 0, 0));
        return i === undefined || !all.temperature_2m || !all.weather_code ? null : Object.assign(say("", all.temperature_2m[i], all.weather_code[i]), { rain: all.precipitation?.[i] ?? 0 });
    }
    // The next twelve hours, [{ at: "21", date, rain }], and what they mean: "rain from 21, dry again at 04", "" when it stays dry.
    readonly property var rain: !now ? [] : Array.from({ length: 12 }, (_, i) => {
        const date = new Date(new Date(clock.date).setMinutes(0, 0, 0) + i * 3600000);
        return { at: Settings.hour(date) + Settings.half(date), date, rain: hourOf(date)?.rain ?? 0 };
    })
    readonly property string rainWords: {
        const wet = one => one.rain >= 0.1, first = rain.findIndex(wet);
        if (first < 0) return "";
        const dry = rain.findIndex((one, i) => i > first && !wet(one));
        return first ? `rain from ${rain[first].at}` + (dry < 0 ? "" : `, dry again at ${rain[dry].at}`) : dry < 0 ? "rain all the time" : `rain until ${rain[dry].at}`;
    }
    // The five days after today: [{ at: "thu", date, warm: "6°", cold: "2°" or "", code, name }]
    readonly property var days: {
        const all = now?.daily;
        return !all?.time || !all.temperature_2m_max || !all.weather_code ? [] : all.time.slice(1).map((day, i) => {
            const date = new Date(day + "T12:00"), cold = all.temperature_2m_min?.[i + 1];
            return Object.assign(say(Qt.locale("en_US").toString(date, "ddd").toLowerCase(), all.temperature_2m_max[i + 1], all.weather_code[i + 1]), { date, cold: isNaN(cold ?? NaN) ? "" : Math.round(cold) + "°" });
        });
    }
    function say(at, warm, code) { return { at, warm: Math.round(warm) + "°", code, name: name(code) } }

    // The WMO codes Open-Meteo uses.
    function name(code) {
        return [[0, "clear"], [1, "mostly clear"], [2, "partly cloudy"], [3, "overcast"], [48, "fog"], [57, "drizzle"], [67, "rain"],
                [77, "snow"], [82, "showers"], [86, "snow showers"], [99, "thunder"]].find(row => code <= row[0])?.[1] ?? "";
    }

    // ---- another town. Only what was typed is sent, once the typing pauses or with `now`.
    property var matches: []           // up to five: { name, where: "England, United Kingdom", region, country, at: "51.5 -0.1" }
    property bool searching: false
    property string trouble: ""        // "no town with that name" or "no network"
    property string sought
    function find(text, now) {
        text = text.trim();
        if (text === sought && (searching || matches.length)) return;
        sought = text;
        matches = [];
        trouble = "";
        searching = text.length > 1;
        if (!searching) return pause.stop();
        pause.interval = now ? 0 : 600;
        pause.restart();
    }
    function choose(match) { file.setText(match.at + "\n" + match.name + "\n"); find("") }
    function off() { file.setText("") }
    Timer {
        id: pause
        onTriggered: {
            if (seek.running) { interval = 100; return restart() }      // the last one is still ending
            seek.asked = root.sought;
            seek.exec(["curl", "-q", "-fsS", "-m", "10", "-A", "weather", "-G", "https://geocoding-api.open-meteo.com/v1/search", "--data-urlencode", "name=" + root.sought, "-d", "count=5", "-d", "language=en"]);
        }
    }
    Process {
        id: seek
        property string asked
        stdout: StdioCollector { id: heard }
        onExited: code => Qt.callLater(() => {
            if (seek.asked !== root.sought) return;
            root.searching = false;
            let all = [];
            try { all = JSON.parse(heard.text).results ?? [] } catch (e) { code = code || 1 }
            const tenth = n => String(Math.round(n * 10) / 10);
            root.matches = all.slice(0, 5).map(m => {
                const name = Notifs.clean(m.name, 40), region = Notifs.clean(m.admin1 ?? "", 40), country = Notifs.clean(m.country ?? "", 40);
                return { name, region, country, where: [region !== name && region, country].filter(part => part).join(", "), at: tenth(m.latitude) + " " + tenth(m.longitude) };
            });
            root.trouble = code ? "no network" : all.length ? "" : "no town with that name";
        });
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
            + "&current=temperature_2m,apparent_temperature,weather_code,wind_speed_10m&hourly=temperature_2m,weather_code,precipitation&daily=sunrise,sunset,weather_code,temperature_2m_max,temperature_2m_min&forecast_days=6&timezone=auto"]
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
