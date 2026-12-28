import QtQuick
import Quickshell.Io
import qs.core

// What one theme's part looks like, as large as there is room. Icons, clock and terminal are the real ones.
Loader {
    id: root
    property var modelData              // the theme
    property string part
    property bool small                 // icons in one row
    readonly property bool high: height > 100
    active: !!modelData && Switch.gives(modelData, part)
    sourceComponent: part === "icons" ? icons : part === "clock" ? clock : part === "fetch" ? fetch : part === "sounds" ? null : picture

    Component {
        id: icons
        Grid {
            topPadding: root.small ? (root.height - 30) / 2 : 6
            columns: root.small ? 9 : 6
            spacing: root.small ? 4 : 8
            Repeater {
                model: root.small ? ["brave", "kitty", "dolphin", "code", "steam", "blender", "obs", "claude"]
                    : ["brave", "kitty", "dolphin", "code", "steam", "heroic", "lutris", "blender", "obs", "mpv", "bitwarden", "mullvad", "qbittorrent", "claude", "editor", "settings"]
                Image { required property string modelData; width: root.small ? 30 : 32; height: width; sourceSize: Qt.size(32, 32); source: Themes.folder + root.modelData.id + "/icons/" + modelData + ".svg" }
            }
        }
    }
    Component {
        id: clock
        Item {
            Loader {
                scale: item ? Math.min(1, parent.width / item.implicitWidth, parent.height / item.implicitHeight) : 1
                transformOrigin: Item.TopLeft
                readonly property string of: root.modelData?.id ?? ""
                onOfChanged: if (of) { Themes.loadFonts(of); setSource(Themes.folder + of + "/Clock.qml", { t: Themes.of(of) }) }
            }
        }
    }
    // The logo of fetch/, which is text with the colours of a terminal.
    Component {
        id: fetch
        Item {
            FileView { id: logo; path: Themes.folder + root.modelData.id + "/fetch/logo.txt"; blockLoading: true; printErrors: false }
            Text {
                anchors.verticalCenter: root.high ? undefined : parent.verticalCenter
                scale: Math.min(1, parent.width / implicitWidth, parent.height / implicitHeight)
                transformOrigin: root.high ? Item.TopLeft : Item.Left
                textFormat: Text.RichText
                text: root.html(logo.text(), root.modelData)
                font { family: "JetBrains Mono"; pixelSize: 16 }
            }
        }
    }
    function html(text, t) {
        const c = Object.assign(Switch.colours(t), Look.light ? t.apps?.light : t.apps?.dark);
        const palette = Object.assign({ 0: "#0e0e0e", 1: "#ff5a4f", 2: c.accText ?? c.acc, 3: "#ffb000", 4: c.fg, 5: c.fg, 6: "#5f7a00", 7: c.fg, 8: c.muted, 10: c.acc, 12: c.deep ?? c.line, 13: c.deep ?? c.line, 14: c.muted }, c);
        const colour = n => palette[n] ?? c.fg;
        let ink = c.fg, ground = "", turned = false, out = "";
        text.replace(/\n$/, "").split("\x1b[").forEach((piece, i) => {
            const end = i ? piece.indexOf("m") : -1;      // the first has no code before it
            for (const code of end < 0 ? [] : piece.slice(0, end).split(";").map(Number)) {
                if (code === 0) { ink = c.fg; ground = ""; turned = false }
                else if (code === 7) turned = true;
                else if (code === 39) ink = c.fg;
                else if (code === 49) ground = "";
                else if (code >= 30 && code < 38) ink = colour(code - 30);
                else if (code >= 90 && code < 98) ink = colour(code - 82);
                else if (code >= 40 && code < 48) ground = colour(code - 40);
                else if (code >= 100 && code < 108) ground = colour(code - 92);
            }
            const words = piece.slice(end + 1).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/ /g, "&nbsp;").replace(/\n/g, "<br>");
            const back = turned ? ink : ground;
            if (words) out += `<span style="color:${turned ? c.bg : ink}${back ? ";background-color:" + back : ""}">${words}</span>`;
        });
        return out;
    }
    // <theme>/preview/<part>.png, made once by whoever made the theme.
    Component { id: picture; Image { source: root.part === "cursor" ? Switch.cursorPicture(root.modelData.id, root.modelData.kind) : Themes.folder + root.modelData.id + "/preview/" + root.part + (root.modelData.kind ? "-" + root.modelData.kind : "") + ".png"; fillMode: Image.PreserveAspectFit; horizontalAlignment: root.small ? Image.AlignLeft : Image.AlignHCenter; sourceSize.width: 528; asynchronous: true } }
}
