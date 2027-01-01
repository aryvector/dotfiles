pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// What the owner has chosen, in one file: <state>/aryshell/state.json. bin/aryshell writes it too; both replace it whole,
// so whoever reads it finds one complete choice. (Not called State: QtQuick has one.)
Singleton {
    id: root
    property var data: parse(file.text())

    function none() { return {
        theme: "menu",
        look: "dark",          // or "light"
        sun: false,            // the look follows the day
        wallpaper: {},         // theme: name of the picture, "" for none
        pointers: {},          // how large a cursor is, by its name: { "inari-leaf": 32 }, 28 for the others
        mix: {},               // theme: { window, icons, clock, sounds, cursor, fetch: the theme it comes from, or theme:kind }
        hidden: [],            // widgets that are switched off
        off: [],               // themes the switcher and "next theme" leave out
        motion: "full",        // or "less", "none"
        face: "follow",        // of the theme switcher
        rotate: false,         // another wallpaper every half hour
        work: 25,              // minutes of the focus timer
        rest: 5,
        sounds: false,         // a notification, the end of a timer, the volume: services/Sounds.qml
        saved: [],             // mixes under a name: { name, of (the theme), and what else it keeps }
        // From here on for services/Settings.qml.
        hours: "24",           // or "12"
        week: "monday",        // its first day, or "sunday"
        dates: "day",          // 25 dec, or "month": dec 25
        terminal: ""           // the command of one, "" for $TERMINAL or kitty
    } }

    function parse(text) {
        const all = none();
        let read;
        try { read = JSON.parse(text) } catch (e) { return all }
        // Only what has the right shape: the file may have been edited by hand.
        for (const key in all) {
            const value = read?.[key];
            if (value !== null && typeof value === typeof all[key] && Array.isArray(value) === Array.isArray(all[key])) all[key] = value;
        }
        return all;
    }
    // The login screen cannot read a home: it gets two words. The link is there after install.sh --login only.
    readonly property string shown: data.theme + " " + data.look
    onShownChanged: Quickshell.execDetached(["sh", "-c", '[ ! -e "$1" ] || printf "%s\\n" "$2" >"$1"', "sh", file.path.replace("state.json", "login"), shown])

    function set(change) {
        data = Object.assign({}, data, change);
        file.setText(JSON.stringify(data, null, 2) + "\n");
    }

    FileView {
        id: file
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/aryshell/state.json"
        blockLoading: true
        blockWrites: true
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoaded: { const read = root.parse(text()); if (JSON.stringify(read) !== JSON.stringify(root.data)) root.data = read }
        // A file that is not there cannot be watched.
        onLoadFailed: error => { if (error === FileViewError.FileNotFound) root.set(root.none()) }
    }
}
