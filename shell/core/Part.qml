import QtQuick

// One piece of the theme that is on: <theme>/<name>.qml, or the main menu's when the theme has none. A window or an
// item; an item fills this one. Every piece gets `t`, its own theme, and `props`. See themes/README.md.
Item {
    id: root
    required property string name
    property var props: ({})
    property bool fit: false       // an item keeps its own size, or a smaller one when it would not fit in here
    property bool hold: false      // it is there all the time, so a new one stays hidden until its turn
    property var object: null      // the piece on the screen
    property string theme          // whose it is
    property string asked          // whose it should be: a theme without this piece gets the main menu's, and keeps it
    property var coming: null      // { theme, object, failed } while a change is made
    property var old: null
    readonly property bool ready: !coming || !!coming.failed || !!coming.object && coming.object.ready !== false
    onReadyChanged: if (coming && ready) Qt.callLater(Themes.look)

    Component.onCompleted: {
        Themes.parts.push(root);
        asked = Themes.sourceOf(name, Themes.next ?? Themes.now);
        make(asked, Component.PreferSynchronous, (made, id, error) => {
            if (!made && error && id !== "menu") {
                asked = "menu";
                Themes.say(`${id} has an error, this part comes from the main menu: ${error}`);
                make("menu", Component.PreferSynchronous, (made, id, error) => { object = made; theme = id; if (error) Themes.lost = true });
            } else { object = made; theme = id; if (error) Themes.lost = true }
            if (hold && object) object.visible = true;
        });
    }
    Component.onDestruction: {
        Themes.parts = Themes.parts.filter(part => part !== root);
        for (const piece of [object, old, coming?.object]) piece?.destroy();
    }

    // Calls done(piece or null, theme, error).
    function make(id, mode, done) {
        Themes.loadFonts(id);
        const url = Themes.folder + id + "/" + name + ".qml", component = Qt.createComponent(url, mode);
        const built = (made, error) => { component.destroy(); done(made, id, error) };
        const loaded = () => {
            if (component.status === Component.Error) {
                const text = component.errorString().trim();
                if (!text.startsWith(url + ": No such file")) {
                    console.warn(text);
                    return built(null, text.split("\n").pop().replace(/^.*\/themes\//, ""));
                }
                component.destroy();
                return id === "menu" ? done(null, id, "") : make("menu", mode, done);
            }
            const incubator = component.incubateObject(root, Object.assign({ t: Qt.binding(() => Themes.of(id)) }, hold ? { visible: false } : {}, props), mode === Component.Asynchronous ? Qt.Asynchronous : Qt.Synchronous);
            const made = () => {
                const piece = incubator.object;
                if (incubator.status !== Component.Ready) return built(null, name + ".qml could not be made, the log says why");
                if (piece instanceof Item && fit) piece.scale = Qt.binding(() => Math.min(1, width / piece.implicitWidth, height / piece.implicitHeight));
                else if (piece instanceof Item) piece.anchors.fill = root;
                built(piece, "");
            };
            if (incubator.status === Component.Loading) incubator.onStatusChanged = made; else made();
        };
        if (component.status === Component.Loading) component.statusChanged.connect(loaded); else loaded();
    }

    function prepare(id) {
        if (id === theme || id === asked) return;
        const mine = coming = { theme: id, object: null, failed: false };
        make(id, Component.Asynchronous, (made, from, error) => {
            if (coming !== mine) return made?.destroy();   // given up in the meantime
            if (error) Themes.error = error;
            coming = { theme: from, asked: id, object: made, failed: !made };
        });
    }
    function show() {
        if (!coming) return;
        old = object;
        object = coming.object;
        theme = coming.theme;
        asked = coming.asked;
        coming = null;
        if (hold && object) object.visible = true;
    }
    function forget() { coming?.object?.destroy(); coming = null }
    function drop() { old?.destroy(); old = null }
}
