import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.core
import qs.services

// Only for check-fit.py, which puts it into its copy of the shell. It opens what a hand would open, goes through everything
// a theme has drawn, and says which words leave the frame they stand in, are cut off hard or run into other words.
Scope {
    id: root

    // ---- the windows of the theme: each has put itself into the list, see check-fit.py
    function find(test) { return FitList.windows.filter(one => { try { return one && test(one) } catch (e) { return false } }) }
    function windows() { return [...find(one => one.visible), ...Themes.parts.filter(part => part.name === "Bar").map(part => part.object.bar), ...stage.visible ? [stage] : []] }

    // ---- shapes: four corners on the screen, whatever leans or turns in between
    function corners(item, x, y, w, h) { return [[x, y], [x + w, y], [x + w, y + h], [x, y + h]].map(([x, y]) => { const p = item.mapToItem(null, x, y); return [p.x, p.y] }) }
    // How far a point lies outside of a shape, in pixels; less than 0 is inside.
    function outside(shape, [x, y]) {
        const area = shape.reduce((sum, [ax, ay], i) => { const [bx, by] = shape[(i + 1) % 4]; return sum + ax * by - bx * ay }, 0);
        return Math.max(...shape.map(([ax, ay], i) => { const [bx, by] = shape[(i + 1) % 4], long = Math.hypot(bx - ax, by - ay) || 1; return (area > 0 ? 1 : -1) * ((by - ay) * (x - ax) - (bx - ax) * (y - ay)) / long }));
    }
    function between(a, b, part) { return [a[0] + (b[0] - a[0]) * part, a[1] + (b[1] - a[1]) * part] }
    function last(list, before, test) { for (let i = before - 1; i >= 0; i--) if (test(list[i])) return i; return -1 }
    // By how much two shapes lie over each other, 0 when a line fits between them.
    function shared(a, b) {
        let least = 1e9;
        for (const shape of [a, b]) shape.forEach((p, i) => {
            const q = shape[(i + 1) % 4], long = Math.hypot(q[0] - p[0], q[1] - p[1]) || 1, nx = (q[1] - p[1]) / long, ny = (p[0] - q[0]) / long;
            const along = s => s.map(([x, y]) => x * nx + y * ny), one = along(a), two = along(b);
            least = Math.min(least, Math.min(Math.max(...one), Math.max(...two)) - Math.max(Math.min(...one), Math.min(...two)));
        });
        return Math.max(0, least);
    }

    // ---- what is painted in a window, the lowest first: words and what can be a frame
    function painted(window) {
        const found = [], go = (item, opacity, clips, path) => {
            if (!item.visible || (opacity *= item.opacity) < 0.15 || !item.width && !item.children.length) return;
            const type = String(item).replace(/^QQuick|_QML.*|_\d+.*|\(.*$/g, "").replace(/^Quick/, "");
            // The words themselves are the first of what holds them: some bring their own ground along.
            // Lines drawn across a page are no frame, a shape as large as what it stands in is one.
            const beside = b => b.width > 0.8 * item.parent?.width;
            const holds = []; for (let one = item; one; one = one.parent) holds.push(one);
            const kids = Array.from({ length: item.children.length }, (_, i) => item.children[i]).map((kid, i) => ({ kid, i })).sort((a, b) => a.kid.z - b.kid.z || a.i - b.i).map(one => one.kid);
            const way = /^(Item|Row|Column|Repeater|Loader|Grid|Flow|Text|MouseArea|Rectangle|ProxyWindowContentItem|Part)$/.test(type) ? path : [type, ...path];
            const inner = item.clip ? [...clips, { shape: corners(item, 0, 0, item.width, item.height), rolls: "contentY" in item }] : clips;
            const own = () => {
                if ("paintedWidth" in item && "elide" in item) { if (item.text && item.color.a > 0.1) found.push(Object.assign(words(item, clips, way), { holds })) }
                else if ("radius" in item && "gradient" in item) { if (!Array.from(item.gradient?.stops ?? []).some(stop => stop.color.a < 0.1) && item.width > 1 && item.height > 1 && (item.color.a > 0.1 || item.border.width > 0 && item.border.color.a > 0.1 && !(item.border.width === 1 && Qt.colorEqual(item.border.color, "black")))) found.push({ shape: corners(item, 0, 0, item.width, item.height), full: item.color.a > 0.85 && opacity > 0.85, type, of: item.parent, far: true }) }
                // A frame stands beside the words or around them. A picture or a drawn shape further out is the ground behind everything.
                else if ("sourceSize" in item) { if (item.status === Image.Ready && item.width > 1) found.push({ shape: corners(item, 0, 0, item.width, item.height), full: false, type, of: item.parent }) }
                else if ("preferredRendererType" in item) { const b = item.boundingRect; if (b.width > 1 && b.height > 1 && beside(b)) found.push({ shape: corners(item, b.x, b.y, b.width, b.height), full: false, solid: opacity > 0.85 && Array.from(item.data).some(part => part.fillGradient || part.fillColor?.a > 0.85), type, of: item.parent }) }
                // A drawing may reach over the edges of what it is drawn for: the item that holds nothing else is its plate.
                else if ("renderStrategy" in item) { const plate = item.parent?.children.length === 1 ? item.parent : item; if (plate.width > 1 && plate.height > 1 && plate.width > 0.8 * plate.parent?.width) found.push({ shape: corners(plate, 0, 0, plate.width, plate.height), full: false, type, of: plate.parent }) }
            };
            for (const kid of kids) if (kid.z < 0) go(kid, opacity, inner, way);
            own();
            for (const kid of kids) if (kid.z >= 0) go(kid, opacity, inner, way);
        };
        go(window.contentItem, 1, [], []);
        return found;
    }
    // The letters themselves: a line of text is higher than they are.
    function words(item, clips, way) {
        const rows = Math.max(1, item.lineCount), w = item.contentWidth, h = item.contentHeight, room = item.width - item.leftPadding - item.rightPadding;
        const side = item.effectiveHorizontalAlignment, x = item.leftPadding + (side === Text.AlignRight ? room - w : side === Text.AlignHCenter ? (room - w) / 2 : 0);
        const tall = item.height - item.topPadding - item.bottomPadding, y = item.topPadding + (item.verticalAlignment === Text.AlignBottom ? tall - h : item.verticalAlignment === Text.AlignVCenter ? (tall - h) / 2 : 0);
        const air = Math.max(0, (h / rows - 0.72 * item.font.pixelSize) / 2);
        const zero = item.mapToItem(null, 0, 0), one = item.mapToItem(null, 0, 1);
        return { text: item.text, shape: corners(item, x, y + air, w, h - 2 * air), box: item.implicitWidth > item.width + 1 || item.wrapMode !== Text.NoWrap ? [w - room, h - tall, item.lineCount] : [0, 0, 1],
            size: item.font.pixelSize * Math.hypot(one.x - zero.x, one.y - zero.y), clips, way, cut: item.truncated, empty: !!item.text.trim() && w < 1 && item.width > 20 };
    }

    function look(short) {
        const said = [];
        for (const window of windows()) {
            const all = painted(window), name = String(window).replace(/_QML.*|\(.*$/g, "").replace("qs::wayland::layershell::WaylandPanelInterface", "window");
            const say = (what, by, one, more = "") => said.push({ what, by: Math.round(by), where: [...one.way.slice(0, 5), name].join(" < "), text: one.text.slice(0, 60), at: one.shape[0].map(Math.round), more });
            // Meant in inari: the hour is cut in two (Sliced), a key stands on the corner of its window (Letter), and the leaning slices of its switcher lie over each other.
            const texts = [];
            all.forEach((one, i) => {
                if (!("text" in one)) return;
                if (one.clips.some(clip => shared(one.shape, clip.shape) <= 0)) return;       // rolled out of its list
                texts.push([one, i]);
                const [wide, , ] = one.box;
                const light = other => other.type === "Rectangle" && one.way[1] === "Tile" && Themes.now.theme === "flood";      // the light on a switch, not a frame
                if (one.empty) say("shows nothing", 0, one);
                if (one.cut && one.text.replace(/[\u3000-\uffef]/g, "WW").length < 13) say("is short and still cut", 0, one);
                if (wide > (one.text.length > 1 ? 2 : one.size / 4)) say("wider than its place", wide, one);
                const ends = [between(one.shape[0], one.shape[3], 0.5), between(one.shape[1], one.shape[2], 0.5)];
                // The middle too: words in the centre of a small plate leave it on both sides.
                const under = [...ends, between(...ends, 0.5)].map(end => last(all, i, other => !("text" in other) && !light(other) && one.holds.slice(0, other.far ? undefined : 4).includes(other.of) && !/^(Edge|Hair|Dots)$/.test(other.type) && outside(other.shape, end) < -1));
                const over = ends.map(end => all.slice(i + 1).some(other => other.full && outside(other.shape, end) < -8));      // the edge of a large letter is air
                if (over[0] !== over[1] && !(name === "WindowSwitcher" && Themes.now.theme === "inari")) say("goes under something", 0, one);
                if ((under[0] !== under[1] || under[2] > under[0]) && !one.way.includes("Strip") && !one.way.includes("Letter")) {                    // the title of closedown stands on the steps of its own grey
                    // The frame is the one that holds one end and not the other, the uppermost of them.
                    const top = Math.max(...under), by = Math.max(...one.shape.map(p => outside(all[top].shape, p)));
                    if (by > 2) say("leaves its frame", by, one, all[top].type + " " + all[top].shape.map(p => p.map(Math.round)).join(" "));
                }
                if (!one.way.includes("Sliced")) for (const clip of one.clips) {
                    const by = Math.max(...(clip.rolls ? ends : one.shape).map(p => outside(clip.shape, p)));
                    if (by > 2 && (!clip.rolls || Math.max(outside(clip.shape, ends[0]), outside(clip.shape, ends[1])) > 2) && ends.some(p => outside(clip.shape, p) < 0)) { say("is cut off", by, one); break }
                }
                const off = Math.max(...one.shape.map(([x, y]) => Math.max(-x, x - window.width)));
                if (off > 2) say("leaves its window", off, one);
            });
            for (let a = 0; a < texts.length; a++) for (let b = a + 1; b < texts.length; b++) {
                const [one, i] = texts[a], [two, j] = texts[b], by = shared(one.shape, two.shape);
                if (one.text.length === 1 && two.text.length === 1 && one.holds[1] === two.holds[1] && by < 0.15 * one.size) continue;      // letters of one word that stand askew
                if (by <= 3 || one.text === two.text || one.text === ":" || two.text === ":") continue;                                                      // the same again is a shadow
                const mid = [0, 1].map(k => { const ends = s => [Math.min(...s.map(p => p[k])), Math.max(...s.map(p => p[k]))], [a0, a1] = ends(one.shape), [b0, b1] = ends(two.shape); return (Math.max(a0, b0) + Math.min(a1, b1)) / 2 });
                if ([...one.clips, ...two.clips].some(clip => outside(clip.shape, mid) > 0)) continue;               // where they meet nothing is shown
                const middle = [0, 1].map(k => two.shape.reduce((sum, p) => sum + p[k] / 4, 0));
                if (all.slice(i + 1, j).some(other => (other.full || other.solid && outside(other.shape, mid) < 0) && outside(other.shape, middle) < 0)) continue;     // the upper one has a ground of its own
                say("runs into other words", by, two, one.text.slice(0, 60));
            }
            if (short) for (const [one] of texts) said.push({ what: "text", by: Math.round(10 * one.size) / 10, where: one.way.slice(0, 5).join(" < "), text: one.text.slice(0, 60), at: one.shape[0].map(Math.round), more: one.cut ? "cut" : "" });
        }
        return said;
    }

    PanelWindow {
        id: stage
        visible: false
        color: "black"
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        Item { id: frame; property var item: null; anchors.fill: parent }
    }

    // ---- what a hand would open
    IpcHandler {
        target: "fit"
        function look(every: bool): string { return JSON.stringify(root.look(every)) }
        function sheet(name: string): void { Busy.toggle(name) }
        function open(): string { return Busy.sheet }
        function theme(): string { return Themes.next ? "" : Themes.now.theme }
        function page(n: int): int { const sheet = root.find(one => "pages" in one && "page" in one)[0]; if (sheet) sheet.page = n; return sheet?.pages.length ?? 1 }
        function drawer(name: string): void { const panel = root.find(one => "drawer" in one && "contentItem" in one)[0]; if (panel) panel.drawer = name }
        function question(what: string): void { Switches.ask = what }
        function edges(open: bool): int { const all = root.find(one => "usable" in one && "open" in one && "right" in one); for (const one of all) one.open = open; return all.length }
        // The lists and leaves under the bar, one after the other: the number of all of them.
        function popout(n: int): int {
            const all = root.find(one => typeof one.toggle === "function" && "middle" in one && "bar" in one), bar = Themes.parts.find(part => part.name === "Bar").object;
            for (const one of all) one.visible = false;
            const one = all[n];
            if (one) { if ("w" in one && !one.w) one.w = Windows.front ?? Windows.teams[0].windows[0]; one.toggle(bar.children[0]) }
            return all.length;
        }
        function command(tab: string): void { Command.show(tab) }
        function clear(): void { Notifs.clear() }
        // How a theme draws the lock, in a plain window: nothing is locked, and there is no field for a password.
        function lock(id: string, login: bool): void {
            for (const old of [frame.item, ...frame.children]) old?.destroy?.();
            stage.visible = !!id;
            if (!id) return;
            const t = Object.assign({}, Themes.of(id), { twelve: true, monthFirst: false });
            const made = Qt.createComponent(t.dir + "Lock.qml"), more = login ? { login: true } : {};
            if (made.status === Component.Error) console.warn(made.errorString());
            const drawn = made.createObject(frame, Object.assign({ t, light: Look.light, user: "maximiliana.hohenberg", typed: 40, message: "The account is locked due to 3 failed logins. (10 minutes left to unlock)", caps: true, layout: "German (no dead keys)", power: "", notices: 100, player: login ? null : Media.player }, more));
            if (drawn) drawn.anchors.fill = frame;
        }
        function said(): void { Command.say("the machine of the neighbours in the attic", "one moment, the photographs of the summer are still being copied") }
        // A machine that is busy with everything.
        function full(): void { Stats.cpu = Stats.gpu = 100; Stats.cpuHeat = Stats.gpuHeat = 100; Stats.memoryAll = 128; Stats.memory = 127.9; Stats.diskAll = 4000; Stats.disk = 3999 }
    }
}
