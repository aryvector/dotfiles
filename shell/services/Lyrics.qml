pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The words of the song that plays, line by line, from lrclib.net. It gets the title and the artist of a song and nothing
// else, only while somebody can see the words, and not at all after "aryshell lyrics off".
Singleton {
    id: root
    readonly property var player: Media.player
    // A browser calls every video a song. One that names no album is a video, and what the owner watches is nobody's business.
    readonly property bool song: !!player && !!player.trackTitle && !!player.trackArtist
        && (!!player.trackAlbum || !/chrom|brave|firefox|librewolf|vivaldi|opera|edge|zen/i.test(player.dbusName + player.identity))
    readonly property bool allowed: off.text().trim() !== "off"
    readonly property string key: song && allowed ? player.trackArtist + "\n" + player.trackTitle : ""
    readonly property bool seen: Windows.bare.length > 0 || Busy.looking

    property var lines: []              // { at, text }: from which second on. Empty when nobody knows the words
    property int index: -1              // the line that is sung, -1 before the first
    readonly property bool here: lines.length > 0
    readonly property string before: lines[index - 1]?.text ?? ""
    readonly property string line: lines[index]?.text ?? ""        // empty while only the music plays
    readonly property string next: lines[index + 1]?.text ?? ""

    // shortcut: remembered until the shell starts again, 100 songs. In a file when that asks the site too often.
    property var known: ({})
    onKeyChanged: { lines = known[key] ?? []; index = -1; if (key && !known[key]) wait.restart(); else wait.stop(); follow() }
    onSeenChanged: if (seen && key && !known[key]) wait.restart(); else follow()
    // Whoever skips through songs asks for none of them.
    Timer { id: wait; interval: 1500; onTriggered: if (root.seen && root.key && !ask.running) { ask.asked = root.key; ask.running = true } }
    Process {
        id: ask
        property string asked
        command: ["curl", "-q", "-fsS", "-m", "20", "--max-filesize", "4000000", "-A", "lyrics", "-G", "https://lrclib.net/api/search",
            "--data-urlencode", "artist_name=" + asked.split("\n")[0], "--data-urlencode", "track_name=" + asked.split("\n")[1]]
        stdout: StdioCollector { id: said }
        onExited: code => Qt.callLater(() => {
            if (code === 0) {
                if (Object.keys(root.known).length >= 100) root.known = {};
                root.known[ask.asked] = root.read(said.text);
            }
            if (ask.asked === root.key) { root.lines = root.known[root.key] ?? []; root.index = -1; root.follow() }
            else if (root.key && !root.known[root.key]) wait.restart();
        })
    }
    // Of all the versions of a song the one that is as long as ours: the words of another one come at the wrong time.
    function read(text) {
        let all = [];
        try { all = JSON.parse(text) } catch (e) { }
        const long = player?.lengthSupported ? player.length : 0;
        const far = one => Math.abs(one.duration - long);
        const best = (Array.isArray(all) ? all : []).filter(one => one.syncedLyrics && (!long || far(one) <= 3)).sort((a, b) => far(a) - far(b))[0];
        const lines = [];
        for (const row of (best?.syncedLyrics ?? "").split("\n")) {
            const words = Notifs.clean(row.replace(/\[[^\]]*\]/g, "").replace(/<\d+:[\d.]+>/g, "").trim(), 200);
            for (const time of row.match(/\[\d+:\d+(\.\d+)?\]/g) ?? []) { const [m, s] = time.slice(1, -1).split(":"); lines.push({ at: 60 * m + Number(s), text: words }) }
        }
        return lines.sort((a, b) => a.at - b.at);
    }

    // It wakes up once for each line, not many times a second to see whether there is a new one.
    function follow() {
        turn.stop();
        if (!here || !seen || !player) return;
        const now = player.position + 0.15;
        let i = -1;
        while (i + 1 < lines.length && lines[i + 1].at <= now) i++;
        index = i;
        if (Media.playing && lines[i + 1]) { turn.interval = Math.max(30, 1000 * (lines[i + 1].at - now) / (player.rate || 1)); turn.start() }
    }
    Timer { id: turn; onTriggered: root.follow() }
    Connections { target: root.player; function onPositionChanged() { root.follow() } function onPlaybackStateChanged() { root.follow() } }

    FileView {
        id: off
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/aryshell/lyrics"
        blockLoading: true
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
    }
}
