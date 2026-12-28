import Quickshell
import Quickshell.Io
import qs.services

// The places of the owner: [name, drawing, path], and how one is opened. The folders are the ones xdg-user-dirs has written down.
Scope {
    id: root
    readonly property string home: Quickshell.env("HOME")
    readonly property var own: Object.assign({}, ...dirs.text().split("\n").map(line => /^XDG_(\w+)_DIR="(.*)"$/.exec(line)).filter(m => m).map(m => ({ [m[1]]: m[2].replace("$HOME", home) })))
    FileView { id: dirs; path: (Quickshell.env("XDG_CONFIG_HOME") || root.home + "/.config") + "/user-dirs.dirs"; blockLoading: true; printErrors: false }
    readonly property var list: [["computer", "computer", "/"], ["home", "folder-home", home], ["desktop", "folder", own.DESKTOP ?? home + "/Desktop"], ["documents", "folder-doc", own.DOCUMENTS ?? home + "/Documents"],
        ["downloads", "folder-down", own.DOWNLOAD ?? home + "/Downloads"], ["pictures", "folder-pic", own.PICTURES ?? home + "/Pictures"], ["music", "folder-note", own.MUSIC ?? home + "/Music"],
        ["videos", "folder-film", own.VIDEOS ?? home + "/Videos"], ["trash", "trash", ""]]
    function of(name) { return list.find(one => one[0] === name) }
    // xdg-open knows nobody for the trash: the file manager takes it.
    function open(name) { Command.start(name === "trash" ? ["sh", "-c", 'exec gtk-launch "$(xdg-mime query default inode/directory)" trash:///'] : ["xdg-open", of(name)[2]]) }
}
