pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import qs.core

// Notifications. Everything in them comes from other programs: it is cut, cleaned and only ever shown as plain text. A
// picture is the one that was sent along or a file here: nothing is loaded from outside, and none is written to disk.
Singleton {
    id: root
    property var all: []           // newest first
    property var shown: []         // have not had their time on the screen yet: critical ones first, then as they came
    // What stands on the screen now, at most three. The others wait for a place, so each has its full time. Over a film or a
    // game only critical ones; on a shared screen and in a recording none. What is left comes right after it.
    readonly property var now: away || seen ? [] : (Busy.on ? shown.filter(note => note.critical) : shown).slice(0, 3)
    // Gone at once and not one after the other: something else has taken the place.
    readonly property bool hidden: away || seen || Busy.on && !now.length
    readonly property bool seen: Busy.shared || Film.on     // by others, now or later
    readonly property bool away: !!Auth.flow || !!Busy.popout || Busy.looking      // the password, or what the owner has just opened there
    property bool quiet: quietFile.text().trim() === "on"
    readonly property int unread: all.filter(note => !note.read).length

    function toggleQuiet() {
        quiet = !quiet;
        quietFile.setText(quiet ? "on\n" : "off\n");
        if (quiet) shown = shown.filter(note => note.critical);
    }
    function readAll() { for (const note of all) note.read = true }
    function clear() { for (const note of all) note.drop() }

    function show(note) {
        const notes = [...shown.filter(other => other !== note), note];
        shown = [...notes.filter(other => other.critical), ...notes.filter(other => !other.critical)];
    }
    function leave(note) {
        shown = shown.filter(other => other !== note);
        if (note.passing) note.drop();
    }
    function gone(note) {
        // The keys go on with the next one, or the one before the last.
        for (const by of [1, -1]) if (chosen === note) move(by);
        if (chosen === note) chosen = null;
        all = all.filter(other => other !== note);
        shown = shown.filter(other => other !== note);
    }

    // ---- the list: the newest first, those of one program and one day together
    SystemClock { id: clock; precision: SystemClock.Hours }
    function days(date) { const noon = time => Math.round(new Date(time).setHours(12, 0, 0, 0) / 86400000); return noon(clock.date) - noon(date) }
    function day(date) { const n = days(date); return n < 1 ? "today" : n < 2 ? "yesterday" : Settings.date(date, n < 7 ? "dddd" : "d MMMM") }
    readonly property var groups: {
        const found = [];
        for (const note of all) {
            const key = day(note.at) + " " + note.app;
            let group = found.find(other => other.key === key);
            if (!group) found.push(group = { key, day: day(note.at), app: note.app, who: note.who, notes: [] });
            group.notes.push(note);
        }
        // `first`: the day changes here, a heading may stand above it.
        return found.map((group, i) => Object.assign(group, { first: group.day !== found[i - 1]?.day }));
    }
    property var chosen: null      // the one the keyboard is at
    function move(by) {
        const notes = [].concat(...groups.map(group => group.notes)), i = notes.indexOf(chosen);
        chosen = notes[i < 0 ? by > 0 ? 0 : notes.length - 1 : Math.max(0, Math.min(notes.length - 1, i + by))] ?? null;
    }
    // Up, down, Enter as a click, Delete as the x. True when it was one of them.
    function key(event) {
        const press = { [Qt.Key_Down]: () => move(1), [Qt.Key_Up]: () => move(-1), [Qt.Key_Return]: () => chosen?.click(), [Qt.Key_Enter]: () => chosen?.click(), [Qt.Key_Delete]: () => chosen?.drop() }[event.key];
        press?.();
        return event.accepted = !!press;
    }
    Connections { target: Busy; function onPopoutChanged() { root.chosen = null } }

    // The program's part holds the pixels, so it goes when all of them take more than 30 MB, the oldest first. The words stay.
    function lighten() {
        let room = 30e6;
        all.forEach((note, i) => { room -= note.weight; if (room < 0 && i && note.weight) { note.kept = true; note.source?.expire() } });
    }

    function clean(text, max) {
        const all = text.slice(0, 4 * max).replace(/[\u0000-\u0009\u000b-\u001f\u007f\u200e\u200f\u202a-\u202e\u2066-\u2069]/g, " ").trim();
        return all.length > max ? all.slice(0, max - 1).trim() + "…" : all;
    }
    // Programs send this markup without asking. Only these tags go, so "a < b" survives.
    function plain(text) {
        return text.slice(0, 20000).replace(/<br\s*\/?>/gi, "\n").replace(/<\/?(b|i|u|a|img)(\s[^>]*)?\/?>/gi, "")
            .replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, '"').replace(/&apos;|&#39;/g, "'").replace(/&amp;/g, "&");
    }

    component Note: QtObject {
        id: note
        required property var source   // the Notification, gone once it is closed or was clicked
        property bool kept: false      // it was clicked and stays in the list, although it is closed for its program
        readonly property date at: new Date()
        property bool read: false
        property bool critical
        property bool passing          // asks not to be kept
        property bool answers          // has something to do on a click
        property int time
        property string app            // the name of the program
        property var who: ({})         // the same for an Emblem
        property string picture        // a url or ""
        readonly property string when: { const n = root.days(at), time = Settings.time(at); return n < 1 ? time : (n < 2 ? "yesterday" : Settings.date(at, n < 7 ? "ddd" : "d MMM")) + " " + time }
        property string title
        property string body
        property var actions: []

        function fill() {
            const n = source;
            app = root.clean(n.appName, 24).replace(/\n/g, " ") || "notice";
            // Both may be the name of an icon, a file or, for the image, the picture itself.
            const pictures = [n.image, n.appIcon].map(url => url.replace(/^image:\/\/icon\//, "").replace(/^\//, "file:///"));
            who = Apps.named(app, root.clean(n.desktopEntry, 100), pictures.find(name => /^[\w.-]{1,100}$/.test(name)) ?? "");
            picture = pictures.find(url => /^(image:\/\/qsimage\/|file:\/\/\/)/.test(url)) ?? "";
            scale.source = picture.startsWith("image:") ? picture : "";
            title = root.clean(root.plain(n.summary), 200).replace(/\n/g, " ");
            body = root.clean(root.plain(n.body), 5000);
            critical = n.urgency === NotificationUrgency.Critical;
            passing = n.transient;
            answers = n.actions.some(a => a.identifier === "default");
            actions = n.actions.filter(a => a.identifier !== "default").slice(0, 3).map(a => ({ id: a.identifier, text: root.clean(a.text, 18) }));
            // Every one leaves by itself unless it is critical, also when a program asks for "never".
            time = n.expireTimeout > 0 ? Math.max(2000, Math.min(20000, n.expireTimeout)) : 6000;
        }
        function run(id) { source?.actions.find(a => a.identifier === id)?.invoke() }
        // Opens it. It stays in the list, and a critical one also on the screen: only the x takes that away.
        function click() {
            kept = !passing;
            run("default");
            read = true;
            if (!critical) root.leave(note);
        }
        function drop() { kept = false; if (source) source.dismiss(); else root.gone(note) }

        // A program changed it. Only a new title brings it back on the screen, or a progress bar would never leave.
        property bool renamed: false
        property var changes: Connections {
            target: note.source
            function onSummaryChanged() { note.renamed = true; note.later.restart() }
            function onBodyChanged() { note.later.restart() }
            function onActionsChanged() { note.later.restart() }
            function onUrgencyChanged() { note.later.restart() }
            function onClosed() {
                note.later.stop();
                note.source = null;
                if (!note.kept) return root.gone(note);
                note.answers = false;
                note.actions = [];
                note.weight = 0;
                if (note.picture.startsWith("image:")) note.picture = "";     // gone with it
            }
        }
        property var later: Timer {
            interval: 0
            onTriggered: {
                note.fill();
                if (note.renamed) {
                    note.read = false;
                    // Taken off first, or the themes would keep the old one with the little time it has left.
                    if (root.free(note)) { root.shown = root.shown.filter(other => other !== note); root.show(note) }
                }
                note.renamed = false;
            }
        }
        // How much memory its picture takes: only a loaded one knows.
        property int weight: 0
        property var scale: Image { cache: false; onStatusChanged: if (status === Image.Ready) { note.weight = 4 * implicitWidth * implicitHeight; source = ""; root.lighten() } }
        Component.onCompleted: fill()
    }
    Component { id: maker; Note {} }

    // On the screen? A critical one always, if need be after a recording. The others not over a game or in a recording: they wait in the list.
    function free(note) { return note.critical || !quiet && !Busy.on && !seen }
    function arrive(note) {
        if (!free(note)) return;
        show(note);
        if (!seen && !note.source.hints["suppress-sound"]) Sounds.play(note.critical ? "critical" : "notice");
    }

    NotificationServer {
        persistenceSupported: true
        actionsSupported: true
        imageSupported: true
        onNotification: n => {
            n.tracked = true;
            const note = maker.createObject(null, { source: n });   // without a parent it goes when nobody shows it any more
            root.all = [note, ...root.all];
            if (root.all.length > 100) root.all[100].drop();
            root.arrive(note);
        }
    }
    FileView { id: quietFile; path: Mode.dir + "/quiet"; blockLoading: true; printErrors: false }
}
