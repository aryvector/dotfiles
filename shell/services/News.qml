pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

// What happens without a press in the shell: the next song, caps lock, wi-fi that goes. Each theme shows it as its own small
// message, Said.qml. Not over a fullscreen window, a game or a film. Brightness and a camera are left to the shell beside us.
Singleton {
    id: root
    // What is found at the start is no news.
    Timer { id: start; interval: 3000; running: true }
    function tell(name, says) { if (!start.running && !Busy.on && !Film.on) Command.say(name, Notifs.clean(says, 64)) }

    // Players send the title and the artist one after the other.
    property string sung: ""
    readonly property string song: Media.playing && Media.title ? [Media.title, Media.artist].filter(text => text).join(" · ") : ""
    onSongChanged: settle.restart()
    Timer { id: settle; interval: 500; onTriggered: if (root.song && root.song !== root.sung) { root.sung = root.song; if (!Busy.looking) root.tell("now playing", root.song) } }

    Connections {
        target: Switches
        // One that was pressed here tells it where it was pressed.
        function onTurned(one) { if (["wifi", "bluetooth", "quiet"].includes(one.name)) root.tell(one.label, one.on ? "on" : "off") }
        function onProfileChanged() { if (Switches.profile && !Busy.sheet && !Busy.popout) root.tell("power profile", Switches.profile) }
    }
    Connections { target: Audio; function onListenerChanged() { if (Audio.listener) root.tell("microphone", Audio.listener + " listens") } }

    // hypr/init.lua says when one of the lock keys was pressed. What it did is asked: caps lock may be another key here.
    property var locks: null
    property var letters: ({})       // the layout of each keyboard
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "custom" && event.data === "aryshell locks") later.restart();
            if (event.name !== "activelayout") return;
            const [board, layout] = event.parse(2);
            if (root.letters[board] && root.letters[board] !== layout) root.tell("keyboard", layout.toLowerCase());
            root.letters = Object.assign({}, root.letters, { [board]: layout });
        }
    }
    Timer { id: later; interval: 60; onTriggered: devices.running = true }
    Process {
        id: devices
        running: true
        command: ["hyprctl", "-j", "devices"]
        stdout: StdioCollector {
            onStreamFinished: {
                let boards = [];
                try { boards = JSON.parse(text).keyboards } catch (e) { return }
                const now = { "caps lock": boards.some(b => b.capsLock), "num lock": boards.some(b => b.numLock) };
                for (const key in now) if (root.locks && root.locks[key] !== now[key]) root.tell(key, now[key] ? "on" : "off");
                root.locks = now;
                root.letters = Object.assign({}, ...boards.map(b => ({ [b.name]: b.active_keymap })), root.letters);
            }
        }
    }
}
