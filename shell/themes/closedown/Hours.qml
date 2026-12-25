import QtQuick
import Quickshell
import qs.services

// The lower edge of the card: the 24 hours of today, with the sun and the next thing to do in them.
Cast {
    id: root
    filled: clock.date.getMinutes() / 60
    blocks: {
        const now = clock.date, marks = {}, today = date => date && date.toDateString() === now.toDateString();
        const mark = (date, what) => { if (today(date)) marks[date.getHours()] = [what, date.getMinutes() / 60] };
        if (Weather.now) { mark(new Date(Weather.now.daily.sunrise[0]), "sunrise"); mark(new Date(Weather.now.daily.sunset[0]), "sunset") }
        if (Todo.next?.time) mark(Todo.next.when, Todo.next.what.slice(0, 6).trim());
        return Array.from({ length: 24 }, (_, i) => ({ text: Settings.twelve ? (i % 12 || 12) + (i < 12 ? "a" : "p") : String(i).padStart(2, "0"), past: i < now.getHours(), now: i === now.getHours(), mark: i === now.getHours() ? "" : marks[i]?.[0] ?? "", at: marks[i]?.[1] ?? 0 }));
    }
    SystemClock { id: clock; precision: SystemClock.Minutes; enabled: root.visible }
}
