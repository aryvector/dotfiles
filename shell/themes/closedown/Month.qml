import QtQuick
import Quickshell

// The upper edge of the card: the days of this month.
Cast {
    id: root
    blocks: {
        const now = clock.date, day = now.getDate(), days = new Date(now.getFullYear(), now.getMonth() + 1, 0).getDate();
        return Array.from({ length: days }, (_, i) => ({ text: String(i + 1), past: i + 1 < day, now: i + 1 === day }));
    }
    SystemClock { id: clock; precision: SystemClock.Hours; enabled: root.visible }
}
