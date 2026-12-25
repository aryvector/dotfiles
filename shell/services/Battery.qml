pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.UPower

// The battery of a laptop. On a computer without one `here` is false, and a theme shows nothing at all.
Singleton {
    id: root
    readonly property var device: UPower.displayDevice
    readonly property bool here: !!device && device.ready && device.isPresent && device.type === UPowerDeviceType.Battery
    readonly property int level: here ? Math.round(100 * device.percentage) : 0      // percent
    readonly property bool plugged: here && !UPower.onBattery
    readonly property bool charging: here && [UPowerDeviceState.Charging, UPowerDeviceState.PendingCharge].includes(device.state)
    readonly property bool full: here && (device.state === UPowerDeviceState.FullyCharged || plugged && level > 99)
    readonly property int most: 10     // percent, at which it says so
    readonly property bool low: here && !plugged && level <= most
    // "2:10" until it is empty, or full while it charges; "" when nobody knows yet.
    readonly property string left: { const s = !here || full ? 0 : charging ? device.timeToFull : plugged ? 0 : device.timeToEmpty; return s > 0 ? Math.floor(s / 3600) + ":" + String(Math.floor(s % 3600 / 60)).padStart(2, "0") : "" }
    readonly property string words: !here ? "" : full ? "full" : charging ? left ? left + " until full" : "charging" : plugged ? "plugged in" : left ? left + " left" : "on battery"

    // Once per discharge: the next warning needs a charger in between.
    property bool warned: false
    onPluggedChanged: if (plugged) warned = false
    onLowChanged: if (low && !warned) { warned = true; Quickshell.execDetached(["notify-send", "-a", "battery", "-i", "battery-caution", "-u", "critical", `Battery at ${level} %`, left ? `${left} left. Plug it in soon.` : "Plug it in soon."]) }
}
