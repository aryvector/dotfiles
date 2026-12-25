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
        mix: {},               // theme: { window, icons, clock, sounds, cursor, fetch: the theme it comes from }
        hidden: [],            // widgets that are switched off
        motion: "full",        // or "less", "none"
        face: "follow",        // of the theme switcher
        rotate: false,         // another wallpaper every half hour
        saved: []              // mixes under a name: { name, of (the theme), and what else it keeps }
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
