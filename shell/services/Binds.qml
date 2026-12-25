pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Every key of the desktop with what it does, as Hyprland has them right now: [{ group, keys, what, app }], one group after the
// other. `app` is the emblem of the program that Super+letter goes to. Keys that only differ in the number are one entry: "super + 1 to 9".
Singleton {
    id: root
    readonly property var groups: ["windows", "workspaces", "shell", "sound and screen", "programs", "other"]
    property var list: []

    // Hyprland names only the action of a bind ("move"). What it was given ("to workspace 3") is still in its Lua state.
    // Of a function it knows the place in the file: the comment above it, in the same paragraph, says what it is for.
    readonly property string givenTo: `local all, files = {}, {}
        local function comment(info)
            local path = info.source:sub(2)
            if not files[path] then
                files[path] = {}
                local file = io.open(path)
                if file then for text in file:lines() do table.insert(files[path], text) end file:close() end
            end
            for i = info.linedefined - 1, 1, -1 do
                local text = files[path][i] or ""
                if not text:find("%S") then return "" end
                local words = text:match("^%s*%-%-[-#%s]*(.-)%s*$")
                if words and words:find("%a") then return words end
            end
            return ""
        end
        for id, call in pairs(debug.getregistry()) do
            if type(id) == "number" and type(call) == "function" then
                local info, line = debug.getinfo(call, "S"), { id, "" }
                if info.what == "C" then
                    for i = 1, 9 do
                        local name, value = debug.getupvalue(call, i)
                        if not name then break end
                        line[i + 1] = tostring(value)
                    end
                else line[2], line[3] = info.short_src:match("[^/]*$") .. ", line " .. info.linedefined, comment(info) end
                all[#all + 1] = table.concat(line, "\\t"):gsub("\\n", " ")
            end
        end
        return table.concat(all, "\\n")`

    function refresh() { binds.running = given.running = true }

    readonly property var modifiers: [[64, "super"], [4, "ctrl"], [8, "alt"], [1, "shift"]]
    readonly property var names: ({ "mouse:272": "left button", "mouse:273": "right button", "mouse:274": "middle button", mouse_up: "wheel up", mouse_down: "wheel down",
        code47: ";", code49: "\`", code82: "keypad -", code86: "keypad +", Return: "enter", Escape: "esc", period: ".", comma: "," })
    function keysOf(bind) {
        const key = bind.keycode > 9 && bind.keycode < 19 ? String(bind.keycode - 9) : bind.key ? names[bind.key] ?? bind.key.replace(/^XF86(Audio|Mon)?/, "").replace(/([a-z])([A-Z])/g, "$1 $2") : names["code" + bind.keycode] ?? "key " + bind.keycode;
        return [...modifiers.filter(m => bind.modmask & m[0]).map(m => m[1]), key.toLowerCase()].join(" + ");
    }

    function place(where) {
        const step = where.match(/^[mre]?~?([+-]\d+)$/);
        return step ? step[1] > 0 ? "the next workspace" : "the workspace before" : where.startsWith("empty") ? "an empty workspace" : "workspace " + where.replace(/^m~/, "");
    }
    // What the lines for a shell mean that are usual on a key. The first that fits.
    readonly property var lines: [
        [/^hyprctl kill/, "close a window that hangs: click on it"], [/^hyprpicker/, "take a colour from the screen"],
        [/set-mute\s+\S*(SOURCE|microphone)|mic-mute/i, "microphone off or on"], [/set-mute|volume-mute/, "sound off or on"],
        [/set-volume.*\d%?\+|volume-up/, "louder"], [/set-volume.*\d%?-|volume-down/, "quieter"],
        [/^brightnessctl.*(\+\d|\d%?\+)|brightness-up/, "brighter"], [/^brightnessctl.*\d%?-|brightness-down/, "darker"],
        [/^playerctl.*(play-pause|play|pause)|media (toggle|play|pause)/, "play or pause"], [/^playerctl.*next|media next/, "the next song"], [/^playerctl.*previous|media previous/, "the song before"],
        [/screenshot-region.*clipboard/, "screenshot of a part of the screen, to the clipboard"], [/screenshot-region|^grim.*slurp|aryshell'? screenshot/, "screenshot of a part of the screen"], [/screenshot-full|^grim/, "screenshot of the whole screen"],
        [/launcher \/emo/, "emoji"], [/panel-toggle launcher/, "launcher"], [/panel-toggle clipboard/, "clipboard"], [/panel-toggle wallpaper/, "wallpaper"], [/panel-toggle session/, "log out, restart or shut down"],
        [/control-center notifications/, "notifications"], [/control-center/, "control center"], [/settings-toggle/, "settings"], [/window-switcher/, "window switcher"], [/caffeine/, "stay awake"], [/session lock|^loginctl lock-session|^hyprlock/, "lock the screen"]
    ]
    // "kitty -e btop" is btop, "dolphin" is files.
    function program(line) {
        const words = line.replace(/^uwsm app -- /, "").match(/^\S*(?:kitty|alacritty|foot|ghostty) -e (.+)/)?.[1] ?? line.replace(/^uwsm app -- /, "");
        const word = words.split(/\s+/)[0].replace(/^.*\//, "").replace(/['"]/g, "");
        const name = Apps.known.find(k => k[0].test(word))?.[2] ?? (DesktopEntries.applications.values.find(entry => entry.command[0]?.split("/").pop() === word) ?? DesktopEntries.heuristicLookup(word))?.name ?? word;
        return name.toLowerCase() + (/--new-window/.test(line) ? ", a new window" : "");
    }
    function whatOf(bind, given) {
        if (bind.description) return bind.description.replace(/^(go to )([\w.-]+)$/, (all, to, word) => to + program(word));
        const first = given[0] ?? "", way = ["up", "to the right", "down", "to the left"][/^\d\.0$/.test(first) ? parseInt(first) : -1];
        switch (bind.dispatcher.match(/^HL\.Dispatcher\((\w+)\)$/)?.[1]) {
        case "exec_cmd": return first ? lines.find(line => line[0].test(first))?.[1] ?? "start " + program(first) : "start a program";
        case "focus": return way ? "go to the window " + way.replace("up", "above").replace("down", "below") : "go to " + place(first);
        case "move": return way ? "move the window " + way : first ? (given[1] === "true" ? "send" : "take") + " the window to " + place(first) : "move the window";
        case "close": return "close the window";
        case "kill": return "end the program of the window";
        case "float": return "float or tile the window";
        case "fullscreen": return first === "1.0" ? "make the window as large as the screen, with the bar" : "fullscreen";
        case "drag": return "drag the window";
        case "resize": return "resize the window";
        case "cycle_next": return "the next window";
        case "toggle_special": return "show or hide the scratchpad";
        case "exit": return "log out";
        case "layout": return first === "togglesplit" ? "turn the split" : "layout: " + first;
        case undefined: return given[1] ? given[1].split(/[,.:;](?:\s|$)/)[0].slice(0, 90).toLowerCase() : "a script of your own · " + first;
        default: return bind.dispatcher.replace(/^HL\.Dispatcher\((.*)\)$/, "$1").replace(/_/g, " ") + (first && first !== "nil" ? " " + first : "");
        }
    }
    // By the words, so a key with a description of its own finds its place too.
    function groupOf(what) {
        const all = [
            ["shell", /^(lock|stay awake|launcher|config|dashboard|notifications|control center|clipboard|emoji|settings|wallpaper|log out|back to the shell)|\btheme\b/],
            ["workspaces", /workspace|scratchpad|monitor/], ["windows", /window(?! *$)|\bwindow$|split|fullscreen|full screen|\btiles?\b|layout/],
            ["sound and screen", /sound|volume|microphone|louder|quieter|song|\bplay\b|pause|bright|darker|screen|record|colou?r|zoom/],
            ["programs", /^(start|go to|open) |^(terminal|browser|files|editor)$/]];
        return (/^start /.test(what) ? "programs" : all.find(([, words]) => words.test(what))?.[0]) ?? "other";
    }
    // "super + 1 = go to workspace 1", "super + 2 = go to workspace 2" and so on in one.
    function together(binds) {
        const found = [];
        for (const bind of binds) {
            const [, keys, digit] = bind.keys.match(/^(.*\+ )(\d)$/) ?? [], what = digit && bind.what.endsWith(" " + digit) ? bind.what.slice(0, -1) : null;
            const run = what ? found.find(other => other.start === keys && other.of === what && other.to === digit - 1) : null;
            if (run) run.to = Number(digit);
            else found.push(what ? { start: keys, of: what, from: Number(digit), to: Number(digit) } : bind);
        }
        return found.map(one => !one.start ? one : { keys: one.start + (one.to > one.from ? one.from + " to " + one.to : one.to), what: one.of + (one.to > one.from ? one.from + " to " + one.to : one.to) });
    }
    function build() {
        if (binds.running || given.running) return;
        const values = {};
        for (const line of given.stdout.text.split("\n")) {
            const [id, ...rest] = line.split("\t");
            values[id] = rest;
        }
        // What the window switcher listens to while it is open explains itself there. One that lets the key through and says
        // nothing only watches: the main menu does that with the mouse.
        const all = together(JSON.parse(binds.stdout.text || "[]").filter(bind => !bind.submap && (bind.description || !bind.non_consuming)).map(bind => {
            const summons = bind.description.match(/^go to ([\w.-]+)$/)?.[1];
            return { keys: keysOf(bind), what: whatOf(bind, values[bind.arg] ?? []), app: summons ? Apps.known.find(k => k[0].test(summons))?.[1] ?? "" : "" };
        }))
            .map(bind => Object.assign({ group: groupOf(bind.what) }, bind));
        list = [].concat(...groups.map(group => all.filter(bind => bind.group === group)));
    }

    Process { id: binds; command: ["hyprctl", "binds", "-j"]; stdout: StdioCollector { onStreamFinished: Qt.callLater(root.build) } onExited: Qt.callLater(root.build) }
    Process { id: given; command: ["hyprctl", "repl", root.givenTo]; stdout: StdioCollector { onStreamFinished: Qt.callLater(root.build) } onExited: Qt.callLater(root.build) }
}
