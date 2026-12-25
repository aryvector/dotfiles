pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Networking

// What comes in over the wires and the Wi-Fi, in megabytes per second. A VPN runs inside these, so it does not count twice.
Singleton {
    id: root
    readonly property var cards: Networking.devices.values.filter(d => d.type === DeviceType.Wired || d.type === DeviceType.Wifi)
    readonly property bool online: cards.some(d => d.connected)
    // The cable first: the machine sends everything through it when both are there.
    readonly property var card: cards.find(d => d.connected && d.type === DeviceType.Wired) ?? cards.find(d => d.connected) ?? cards[0] ?? null
    readonly property string kind: card?.type === DeviceType.Wifi ? "wifi" : "cable"
    readonly property int bows: kind === "wifi" ? 1 + Math.round(3 * (card.networks.values.find(n => n.connected)?.signalStrength ?? 0)) : 0     // 1 to 4, for NetMark
    readonly property string words: !online ? "no connection" : kind === "cable" ? "cable" : "wi-fi"
    property string rate: "0.0"      // what comes in, mb/s
    property string up: "0.0"        // what goes out
    property real bytes: -1
    property real sent: 0
    property real at

    function read() {
        file.reload();
        const names = cards.filter(d => d.connected).map(d => d.name);
        const sum = file.text().split("\n").map(line => line.trim().split(/[:\s]+/)).filter(f => names.includes(f[0])).reduce((all, f) => [all[0] + Number(f[1]), all[1] + Number(f[9])], [0, 0]);
        const now = Date.now(), mb = n => { const v = Math.max(0, n) / (now - at) / 1000; return v.toFixed(v < 1 ? 2 : 1) };      // idle traffic would read 0.0
        if (bytes >= 0 && now > at) { rate = mb(sum[0] - bytes); up = mb(sum[1] - sent) }
        [bytes, sent] = sum;
        at = now;
    }

    FileView { id: file; path: "/proc/net/dev"; blockAllReads: true }
    Timer {
        interval: 2000
        repeat: true
        triggeredOnStart: true
        running: root.online && !Busy.on
        onRunningChanged: root.bytes = -1
        onTriggered: root.read()
    }
}
