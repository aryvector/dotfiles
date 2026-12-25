pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import qs.core

// Notifications. Everything in them comes from other programs: it is cut, cleaned and only ever shown as plain text,
// and pictures are left out, so nothing is loaded.
Singleton {
    id: root
    property var all: []           // newest first
    property var shown: []         // on the screen right now, newest first
    property bool quiet: quietFile.text().trim() === "on"
    readonly property int unread: all.filter(note => !note.read).length

    function toggleQuiet() {
        quiet = !quiet;
        quietFile.setText(quiet ? "on\n" : "off\n");
        if (quiet) shown = shown.filter(note => note.critical);
    }
    function readAll() { for (const note of all) note.read = true }
    function clear() { for (const note of all) note.drop() }

    // Three at a time. Critical ones wait for their turn, the others are in the list behind the bell.
    function show(note) {
        const notes = [note, ...shown.filter(other => other !== note)];
        while (notes.length > 3) {
            const passing = notes.filter(other => !other.critical);
            if (!passing.length) break;
            notes.splice(notes.indexOf(passing[passing.length - 1]), 1);
        }
        shown = notes;
    }
    function leave(note) {
        shown = shown.filter(other => other !== note);
        if (note.passing) note.drop();
    }

    function clean(text, max) {
        return text.slice(0, 4 * max).replace(/[\u0000-\u0009\u000b-\u001f\u007f\u200e\u200f\u202a-\u202e\u2066-\u2069]/g, " ").trim().slice(0, max);
    }
    // Programs send this markup without asking. Only these tags go, so "a < b" survives.
    function plain(text) {
        return text.slice(0, 20000).replace(/<br\s*\/?>/gi, "\n").replace(/<\/?(b|i|u|a|img)(\s[^>]*)?\/?>/gi, "")
            .replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, '"').replace(/&apos;|&#39;/g, "'").replace(/&amp;/g, "&");
    }

    component Note: QtObject {
        id: note
        required property var source   // the Notification, gone once it is closed
        readonly property date at: new Date()
        property bool read: false
        property bool critical
        property bool passing          // asks not to be kept
        property bool answers          // has something to do on a click
        property int time
        property string app
        property string title
        property string body
        property var actions: []

        function fill() {
            const n = source;
            app = root.clean(n.appName, 24).replace(/\n/g, " ") || "notice";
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
        function drop() { source?.dismiss() }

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
                root.all = root.all.filter(other => other !== note);
                root.shown = root.shown.filter(other => other !== note);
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
        Component.onCompleted: fill()
    }
    Component { id: maker; Note {} }

    // On the screen? A critical one always, the others not over a game or in a recording: they wait in the list.
    function free(note) { return note.critical || !quiet && !Busy.on && !Film.on }
    function arrive(note) { if (free(note)) show(note) }

    NotificationServer {
        persistenceSupported: true
        actionsSupported: true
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
