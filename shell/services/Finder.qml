pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Files by name and folders with a project in them. Only inside the home folder, and never in a hidden folder or one
// that holds secrets (.ssh, .gnupg, .password-store and .local/share/keyrings are hidden ones).
Singleton {
    id: root
    readonly property string home: Quickshell.env("HOME")
    readonly property var skip: ["-name", ".?*", "-prune", "-o", "(", "-name", "node_modules", "-o", "-name", "__pycache__", "-o", "-iname", "*keyring*", "-o", "-iname", "*password-store*", "-o", "-iname", "*gnupg*", ")", "-prune", "-o"]

    property var files: []         // [{ path, folder }], unsorted
    property bool searching: false
    property var projects: []      // paths, last changed first
    property string wanted

    // Looks once the typing pauses. An empty text stops it.
    function look(text) {
        wanted = text.trim();
        files = [];
        find.running = false;
        searching = wanted.length > 1;
        if (searching) pause.restart(); else pause.stop();
    }
    function refreshProjects() { repos.running = true }

    Timer {
        id: pause
        interval: 150
        onTriggered: {
            if (find.running) return pause.restart();    // the last one is still ending
            find.found = [];
            // Each word has to be in the name. The words are arguments of find, no shell sees them.
            find.command = ["find", root.home, "-mindepth", "1", ...root.skip,
                ...[].concat(...root.wanted.split(/\s+/).map(word => ["-iname", "*" + word.replace(/[\\*?\[\]]/g, "\\$&") + "*"])), "-printf", "%y\\t%p\\0"];
            find.running = true;
        }
    }
    Process {
        id: find
        property var found: []
        stdout: SplitParser {
            splitMarker: "\0"
            onRead: line => {
                if (find.found.length < 3000) find.found.push({ folder: line[0] === "d", path: line.slice(2) });
                else find.running = false;
            }
        }
        onExited: if (!pause.running && root.searching) { root.files = found; root.searching = false }
    }
    Process {
        id: repos
        property var found: []
        command: ["find", root.home, "-maxdepth", "6", "-name", ".git", "-printf", "%T@\\t%h\\0", "-prune", "-o", ...root.skip, "-false"]
        stdout: SplitParser { splitMarker: "\0"; onRead: line => repos.found.push(line.split("\t")) }
        onStarted: found = []
        onExited: root.projects = found.sort((a, b) => b[0] - a[0]).map(repo => repo[1])
    }
}
