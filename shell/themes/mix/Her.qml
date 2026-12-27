import QtQuick
import Quickshell
import qs.services

// What she can say now, the most pressing first: [{ who, hearts, line, small }]. Each line comes from the weather, the tasks,
// the messages, the song, the battery or the hour, and is not there without them. She never makes a fact up.
QtObject {
    id: root
    readonly property var clock: SystemClock { precision: SystemClock.Minutes }
    readonly property int hour: clock.date.getHours()
    readonly property int part: hour < 5 ? 3 : hour < 12 ? 0 : hour < 18 ? 1 : hour < 22 ? 2 : 3
    readonly property var parts: ["morning", "afternoon", "evening", "night"]
    readonly property var pages: [battery, late, weather, task, notes, song, hello].filter(page => page)

    readonly property var battery: !Battery.here || !Battery.low ? null : { who: "battery", hearts: Battery.level / 100, line: `${Battery.level} percent left. plug us in?`, small: Battery.words }
    readonly property var next: Todo.next ?? Todo.tasks[0] ?? null
    function due(task) { return !task.when ? "no hurry" : (task.when.toDateString() === clock.date.toDateString() ? "today" : Settings.date(task.when, "ddd d MMM").toLowerCase()) + (task.time ? " at " + Settings.time(task.when) : "") }
    readonly property var late: { const one = Todo.tasks.find(task => Todo.late(task)); return one ? { who: "to do", hearts: 0, line: `${one.what}? it was due.`, small: "due " + due(one) } : null }
    readonly property var task: !next || late ? null : { who: "to do", hearts: Todo.done.length / Math.max(1, Todo.every.length), line: `${next.what} first. then you are mine.`, small: due(next) + (Todo.tasks.length > 1 ? `, ${Todo.tasks.length - 1} more after it` : "") }
    readonly property var notes: !Notifs.unread ? null : { who: "messages", hearts: -1, line: Notifs.unread === 1 ? "one line came in for you." : `${Notifs.unread} lines came in for you.`, small: "from " + Notifs.all.filter(note => !note.read).map(note => note.app.toLowerCase()).filter((app, i, all) => all.indexOf(app) === i).slice(0, 3).join(", ") }
    readonly property var song: !Media.here || !Media.title ? null : { who: "song", hearts: Audio.muted ? 0 : Math.min(1, Audio.volume / 100), line: Media.playing ? `${Media.title}. sit down and listen with me?` : "you stopped the song. shall it go on?", small: Media.artist || Media.title }
    readonly property var hello: ({ who: parts[part], hearts: -1, line: [ "good morning. what do we do today?", "still here with you. what is next?", "good evening. slow down a little?", "it is late. do not stay up for me."][part], small: Settings.date(clock.date, "dddd d MMMM").toLowerCase() })

    readonly property int code: Weather.now?.current?.weather_code ?? -1
    readonly property int sky: code < 0 ? -1 : code < 2 ? 0 : code < 4 ? 1 : code < 50 ? 2 : code < 70 || code >= 80 && code < 83 ? 3 : code < 80 || code < 90 ? 4 : 5
    readonly property var weather: {
        if (sky < 0) return null;
        const warm = Math.round(Weather.now.current.temperature_2m), day = part < 2, tomorrow = Weather.days[0];
        const more = [day ? "take the long way home!" : "look up, all the stars are out.", day ? "come outside with me?" : "walk with me anyway?", "hold on to my sleeve.", "share your umbrella?", "walk me to the train?", "stay in with me."][sky];
        return { who: "weather", hearts: [1, 0.8, 0.5, 0.34, 0.67, 0.2][sky], line: `${warm} ${Math.abs(warm) === 1 ? "degree" : "degrees"} and ${Weather.name(code)}. ${more}`,
            small: Weather.rainWords || (tomorrow ? `tomorrow ${tomorrow.warm}, ${tomorrow.name}` : Weather.town) };
    }
}
