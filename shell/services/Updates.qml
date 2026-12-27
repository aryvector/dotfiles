pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// What could be updated. Asked for when the panel opens, at most once an hour. Installing is a terminal the owner opens.
Singleton {
    id: root
    readonly property bool here: Switches.tools.includes("checkupdates")
    property var list: []          // { name, from, to }
    property string state: ""      // "", "failed" or "known"
    // The kernel, the drivers and what runs since the start change only with a restart.
    readonly property bool restart: list.some(one => /^(linux(-(?!headers|docs|firmware|api).+)?|systemd|glibc|nvidia.*|mesa|hyprland|amd-ucode|intel-ucode)$/.test(one.name) && !/-(headers|docs)$/.test(one.name))
    readonly property bool busy: ask.running
    property real at: 0

    function look() { if (here && Date.now() - at > 3600000) ask.running = true }
    function install() {
        at = 0;
        Busy.sheet = "";
        Quickshell.execDetached([Settings.terminal, "-e", "sh", "-c", "sudo pacman -Syu; printf '\\nenter closes this '; read -r _"]);
    }

    Process {
        id: ask
        command: ["checkupdates", "--nocolor"]
        stdout: StdioCollector { id: said }
        // 0: there are some, 2: there are none.
        onExited: code => {
            root.state = code === 0 || code === 2 ? "known" : "failed";
            if (root.state === "failed") return;
            root.at = Date.now();
            root.list = said.text.split("\n").map(line => /^(\S+) (\S+) -> (\S+)$/.exec(line)).filter(m => m).map(([, name, from, to]) => ({ name, from, to }));
        }
    }
}
