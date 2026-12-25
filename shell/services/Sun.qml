pragma Singleton
import QtQuick
import Quickshell

// When it is day: from sunrise to sunset at the place of the weather, or from 7 to 19 without one. Worked out here, nobody is asked.
Singleton {
    readonly property var day: {
        const place = Weather.place, date = clock.date;
        if (!place) return [7 * 60, 19 * 60];
        const rad = Math.PI / 180, start = new Date(date.getFullYear(), 0, 0), number = Math.floor((date - start) / 86400000);
        const tilt = -23.44 * Math.cos(rad * 360 / 365 * (number + 10)), b = rad * 360 / 365 * (number - 81);
        const late = 9.87 * Math.sin(2 * b) - 7.53 * Math.cos(b) - 1.5 * Math.sin(b);     // minutes, the sun against the clock
        const height = (Math.sin(-0.833 * rad) - Math.sin(place[1] * rad) * Math.sin(tilt * rad)) / (Math.cos(place[1] * rad) * Math.cos(tilt * rad));
        const half = 4 * Math.acos(Math.max(-1, Math.min(1, height))) / rad, noon = 720 - 4 * place[2] - late - date.getTimezoneOffset();
        return [Math.round(noon - half), Math.round(noon + half)];
    }
    readonly property bool up: { const now = clock.date.getHours() * 60 + clock.date.getMinutes(); return now >= day[0] && now < day[1] }
    readonly property string text: {
        const time = m => String(Math.floor((m + 1440) % 1440 / 60)).padStart(2, "0") + ":" + String((m + 1440) % 60).padStart(2, "0");
        return (Weather.place ? "by the sun" : "by the clock") + `: light ${time(day[0])} to ${time(day[1])}`;
    }
    SystemClock { id: clock; precision: SystemClock.Minutes }
}
