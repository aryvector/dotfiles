pragma Singleton
import QtQuick
import Quickshell

// What a bar has to tell, for services/BarMark.qml: each thing as a sign, a number at most, and one word for the pointer.
// What is as usual is not there: a balanced power profile, Bluetooth without a device, a network that rests.
Singleton {
    id: root
    component Mark: QtObject {
        property bool here: true
        property string sign             // the name of a drawing in signs/ of the theme
        property string value
        property string widest: value    // room is kept for this, or the bar twitches with every digit
        property string tail             // a small sign after the number
        property string word
        property bool hot                // wants something now
        property bool off                // there, but switched off
    }
    readonly property var all: ({ song, rec, timer, awake, update, bat, power, vol, net, vpn, bt, bell, settings, date })
    readonly property var names: ["song", "rec", "timer", "awake", "update", "bat", "power", "vol", "net", "vpn", "bt"]     // the order of a bar; the tray and the bell come after

    Mark { id: song; here: Media.here; sign: Media.playing ? "play" : "pause"; value: Media.title; word: Media.playing ? "pause" : "play on"; off: !Media.playing }
    // Our own recording with its time, and without one a program that hears the microphone.
    Mark { id: rec; here: Film.on || !!Audio.listener; sign: "rec"; value: Film.on ? Film.time : ""; widest: value.replace(/\d/g, "8"); word: Film.on ? "stop recording" : Audio.listener + " listens"; hot: true }
    Mark { id: timer; here: Pomodoro.begun; sign: "timer"; value: Math.ceil(Pomodoro.left / 60) + "m"; word: Pomodoro.running ? Pomodoro.name : Pomodoro.name + " waits"; off: !Pomodoro.running }
    Mark { id: awake; here: Switches.here.some(s => s.name === "awake" && s.on); sign: "awake"; word: "stays awake" }
    Mark { id: update; here: Updates.list.length > 0; sign: "update"; value: String(Updates.list.length); word: Updates.list.length === 1 ? "one update" : "updates" }
    Mark { id: bat; here: Battery.here; sign: Battery.charging || Battery.plugged ? "charge" : Battery.low ? "batlow" : "bat" + Math.max(1, Math.min(4, Math.ceil(Battery.level / 25))); value: String(Battery.level); word: Battery.words; hot: Battery.low }
    Mark { id: power; here: !["", "balanced"].includes(Switches.profile); sign: Switches.profile === "saver" ? "saver" : "fast"; word: Switches.profile }
    Mark { id: vol; here: !!Audio.speaker; sign: Audio.muted ? "mute" : "vol" + (Audio.volume < 1 ? 0 : Audio.volume < 34 ? 1 : Audio.volume < 67 ? 2 : 3); value: Audio.muted ? "" : String(Audio.volume); widest: Audio.muted ? "" : Audio.volume > 99 ? "100" : "88"; word: Audio.muted ? "muted" : "volume"; off: Audio.muted }
    Mark { id: net; here: Net.cards.length > 0; sign: !Net.online ? "offline" : Net.kind === "wifi" ? "wifi" + Net.bows : "wired"; value: root.flows && Net.online ? root.brief(Net.rate) : ""; widest: value && (value.length > 4 ? value : "88.8"); tail: value ? "down" : ""; word: Net.words }
    Mark {
        id: vpn
        here: Vpn.state !== ""
        sign: ({ connected: "vpn", connecting: "vpnwait", disconnecting: "vpnwait", error: "vpnblock" })[Vpn.state] ?? "vpnoff"
        value: Vpn.state === "connected" ? Vpn.place : ""
        word: ({ connected: "vpn", connecting: "vpn, a moment", disconnecting: "vpn, a moment", error: "vpn, blocked" })[Vpn.state] ?? "vpn, off"
        hot: Vpn.state === "error"
        off: sign === "vpnoff"
    }
    Mark { id: bt; readonly property var one: Switches.here.find(s => s.name === "bluetooth") ?? null; here: one?.linked.length > 0; sign: "btlink"; word: "bluetooth" }
    Mark { id: bell; sign: Notifs.quiet ? "quiet" : Notifs.unread ? "bellnew" : "bell"; value: Notifs.quiet || !Notifs.unread ? "" : String(Notifs.unread); widest: value.replace(/\d/g, "8"); word: Notifs.quiet ? "quiet" : Notifs.unread ? Notifs.unread === 1 ? "new note" : "new notes" : "no new notes" }
    Mark { id: settings; sign: "settings"; word: "settings" }
    Mark { id: date }

    // The speed stands there while something comes in, and six seconds longer.
    property bool flows: false
    function brief(rate) { const n = Number(rate); return n < 99.95 ? n.toFixed(1) : String(Math.round(n)) }
    readonly property bool busy: Net.online && Number(Net.rate) >= 0.1
    onBusyChanged: if (busy) { rests.stop(); flows = true } else rests.restart()
    Timer { id: rests; interval: 6000; onTriggered: root.flows = false }

    // What a click does. The lists look different in every theme: the answer is the name of the one to open, or nothing.
    function click(what, event) {
        const right = event.button === Qt.RightButton;
        if (what === "song") { if (right) Busy.toggle("dashboard", "media"); else Media.toggle() }
        else if (what === "rec") { if (Film.on) Film.toggle() }
        else if (what === "timer" && !right) Pomodoro.toggle();
        else if (what === "update") Busy.toggle("config", "updates");
        else if (what === "vol" && !right) Audio.mute();
        else if (what === "bell" && right) Notifs.toggleQuiet();
        // A click never switches it off: it would show the real address. The list asks.
        else if (what === "vpn" && Vpn.state === "disconnected") Vpn.connect();
        else if (what === "date") Busy.toggle("dashboard");
        else return { power: "profiles", net: "networks", vpn: "vpn", bt: "devices", bell: "notes" }[what] ?? (Busy.toggle("config"), "");
        return "";
    }
    // For a bar that has to find out if all of it fits: the sum of a number that the things in it have, `but` for one.
    function sum(row, what, but) { let n = 0; for (const child of row.children) if (child !== but && child.visible) n += child[what] ?? 0; return n }
}
