pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Every key of the desktop with what it does, as Hyprland has them right now: [{ keys, what, when }].
Singleton {
    id: root
    property var list: []

    // Hyprland names only the action of a bind ("move"). What it was given ("to workspace 3") is still in its Lua state.
    readonly property string givenTo: `local all = {}
        for id, call in pairs(debug.getregistry()) do
            if type(id) == "number" and type(call) == "function" then
                local info, line = debug.getinfo(call, "S"), { id, "" }
                if info.what == "C" then
                    for i = 1, 9 do
                        local name, value = debug.getupvalue(call, i)
                        if not name then break end
                        line[i + 1] = tostring(value)
                    end
                else line[2] = info.short_src:match("[^/]*$") .. " line " .. info.linedefined end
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
    function whatOf(bind, given) {
        if (bind.description) return bind.description;
        const first = given[0] ?? "", way = ["up", "to the right", "down", "to the left"][/^\d\.0$/.test(first) ? parseInt(first) : -1];
        switch (bind.dispatcher.match(/^HL\.Dispatcher\((\w+)\)$/)?.[1]) {
        case "exec_cmd": return first.replace(/^uwsm app -- /, "").replace(/^noctalia msg (panel-toggle )?/, "noctalia: ").replace(/\S*\/(?=[^\/\s]+)/g, "") || "a program";
        case "focus": return way ? "go to the window " + way.replace("up", "above").replace("down", "below") : "go to " + place(first);
        case "move": return way ? "move the window " + way : first ? "send the window to " + place(first) : "move the window";
        case "close": return "close the window";
        case "float": return "float or tile the window";
        case "fullscreen": return first === "1.0" ? "make the window as large as the screen, with the bar" : "full screen";
        case "drag": return "drag the window";
        case "resize": return "resize the window";
        case "cycle_next": return "the next window";
        case "toggle_special": return "show or hide the scratchpad";
        case "layout": return first === "togglesplit" ? "turn the split" : "layout: " + first;
        case undefined: return first ? "script · " + first : "script";
        default: return bind.dispatcher.replace(/^HL\.Dispatcher\((.*)\)$/, "$1").replace(/_/g, " ") + (first && first !== "nil" ? " " + first : "");
        }
    }
    function build() {
        if (binds.running || given.running) return;
        const values = {};
        for (const line of given.stdout.text.split("\n")) {
            const [id, ...rest] = line.split("\t");
            values[id] = rest;
        }
        // What the party screen listens to while it is open explains itself there.
        list = JSON.parse(binds.stdout.text || "[]").filter(bind => !bind.submap)
            .map(bind => ({ keys: keysOf(bind), what: whatOf(bind, values[bind.arg] ?? []) }));
    }

    Process { id: binds; command: ["hyprctl", "binds", "-j"]; stdout: StdioCollector { onStreamFinished: Qt.callLater(root.build) } onExited: Qt.callLater(root.build) }
    Process { id: given; command: ["hyprctl", "repl", root.givenTo]; stdout: StdioCollector { onStreamFinished: Qt.callLater(root.build) } onExited: Qt.callLater(root.build) }
}
