pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// One note, the same in every theme: $XDG_DATA_HOME/aryshell/note.txt. It is kept while it is typed. The owner may edit the
// file too: what is typed here and not yet kept wins over that.
Singleton {
    id: root
    property string text: file.text().replace(/\n$/, "")
    property bool kept: true
    property string trouble: ""
    function write(words) {
        if (words === text) return;
        text = words;
        kept = false;
        later.restart();
    }
    function keep() {
        later.stop();
        if (kept) return;
        // A file that is there and cannot be read must not be replaced.
        if (!file.loaded && file.problem !== FileViewError.FileNotFound) return trouble = "the note cannot be read";
        file.setText(text ? text + "\n" : "");
    }
    Timer { id: later; interval: 700; onTriggered: root.keep() }
    Connections { target: Busy; function onSheetChanged() { root.keep() } }
    Component.onDestruction: keep()
    FileView {
        id: file
        property int problem: 0
        path: (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") + "/aryshell/note.txt"
        blockLoading: true
        blockWrites: true
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoaded: if (root.kept) root.text = text().replace(/\n$/, "")
        onLoadFailed: error => problem = error
        onSaved: { root.kept = true; root.trouble = "" }
        onSaveFailed: root.trouble = "the note could not be kept"
    }
}
