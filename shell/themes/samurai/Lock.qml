import QtQuick
import Quickshell
import "kit.js" as Kit
import "skin.js" as Skin
import "../../services/when.js" as When

// Draws the lock screen: she draws the sword before the hour. ../../lock.qml takes the keys, one folded paper hangs on the cord for
// every letter. After a wrong password the ground is black, the slabs are split, the papers cut and the flame burns, until one types.
// Everything in 1/1440 of the screen height. No service is used here. Nothing moves but the song's time.
Item {
    id: root
    required property var t
    required property bool light
    required property string user
    required property int typed
    required property string message
    required property bool caps
    required property string layout
    required property string power
    required property int notices
    required property var player    // MprisPlayer or null
    property bool login: false      // nobody is logged in yet, and the keys f1 to f3 are drawn by greeter.qml

    readonly property bool wrong: message !== "" && message !== "checking" && typed === 0
    readonly property var s: Skin.of(t, light && !wrong)
    readonly property bool tall: height > width
    readonly property real unit: tall ? Math.min(width / 1500, height / 2300) : Math.min(width / 2560, height / 1440)
    readonly property string pictures: "file://" + (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") + "/aryshell/samurai/pieces/"
    readonly property date since: new Date()
    readonly property var tones: wrong ? { ground: "#1b0b0a", top: "#150807", corner: "#100606", low: "#150807", near: "#100606", rim: "#7d1a0c", floor: "#0a0506" }
        : light ? { ground: "#f1ede6", top: "#dcefeb", corner: "#a9e0db", low: "#8fded8", near: "#35c4bd", rim: "#0d5f63", floor: "#f7f4ee" }
        : { ground: Kit.C.red, top: "#de3b22", corner: "#bb2914", low: "#de3b22", near: "#bb2914", rim: "#8e1b0b", floor: "#1a0a08" }
    readonly property color quiet: s.light ? s.sub : "#e4d3ce"
    readonly property color bad: s.light ? s.accText : "#ff9a78"

    SystemClock { id: clock; precision: SystemClock.Minutes }

    Item {
        id: page
        width: root.width / root.unit; height: root.height / root.unit
        scale: root.unit
        transformOrigin: Item.TopLeft
        readonly property real low: height - 1440        // what hangs at the lower edge
        readonly property real rise: root.tall ? 200 : 0 // on an upright screen the password has a line of its own
        readonly property real mid: width / 2

        // ---- the ground and the hour
        Draw {
            anchors.fill: parent
            readonly property string hour: When.hour(clock.date, root.t.twelve)
            readonly property string minute: Qt.formatTime(clock.date, "mm")
            on: [root.tones, hour, minute, width, height]
            draw: (c, w, h) => {
                const o = root.tones, bad = root.wrong, k = w / 2560, up = page.low - page.rise;
                c.fillStyle = o.ground; c.fillRect(0, 0, w, h);
                const wide = (y, draw) => { c.save(); c.translate(0, y); c.scale(k, 1); draw(); c.restore() };
                wide(0, () => {
                    Kit.path(c, "M0 0H900C760 110 560 90 420 200C260 320 210 270 0 390Z", o.top); Kit.path(c, "M2560 0V530C2440 490 2420 350 2260 300C2110 250 2080 100 1880 0Z", o.top);
                    Kit.path(c, "M0 0H520C430 90 300 90 200 180C120 250 60 230 0 270Z", o.corner); Kit.path(c, "M2560 0V300C2470 270 2430 180 2330 160C2230 130 2200 60 2120 0Z", o.corner);
                });
                wide(up, () => Kit.path(c, "M0 1840V760C240 700 330 840 560 800C820 760 900 900 1130 880C1400 850 1500 960 1760 900C2040 830 2130 700 2320 740C2440 760 2500 700 2560 690V1840Z", o.low));
                const cols = bad ? { cold: Kit.C.red, mid: "#ff8a5a", hot: Kit.C.red, scr: "#c62f18" } : root.light ? Kit.DAY : { cold: Kit.C.white, mid: "#ffe6b4", hot: Kit.C.white, scr: "#d9cfca" };
                const high = root.tall ? 540 : 660 + page.low * 0.8, one = (root.tall ? 690 : 429) / (high / 2), cut = { gap: 15, sx: one, h: high, heat: .5, cols, bg: o.top, shift: bad ? 70 : 20, cutgap: bad ? 16 : 5 };
                const left = root.tall ? 45 : 52, right = root.tall ? 45 : w - 970, second = root.tall ? 78 + high + 34 : 78, lean = bad ? 26 : 0;
                const single = hour.length === 1 ? (root.tall ? 352 : 222) : 0;
                Kit.start(5);
                Kit.time(c, hour, Object.assign({ x: left + single - lean, y: 78, cut: [left + 468, 78 + high * .55, 24] }, cut));
                Kit.time(c, minute, Object.assign({ x: right - lean, y: second, cut: [right + 390, second + high * .55, 24] }, cut));
                wide(up, () => { Kit.path(c, "M0 1840V880C170 800 330 930 500 900C700 860 800 1010 980 1000C1180 990 1300 1100 1500 1060V1840Z", o.near); Kit.path(c, "M2560 1840V820C2440 820 2380 900 2230 900C2050 900 1960 1040 1800 1050C1600 1060 1500 1160 1300 1140V1840Z", o.near) });
            }
        }

        // ---- her
        Image { id: figure; x: page.mid - 1276; y: 62 + page.low - page.rise; width: 2544; height: 1178; source: root.pictures + "lock.png"; asynchronous: true; mipmap: true }
        Loader { active: figure.status === Image.Error; x: page.mid - 900; y: 90 + page.low - page.rise; scale: 0.9; transformOrigin: Item.TopLeft; sourceComponent: Moon { s: root.s; ground: root.tones.ground } }

        // ---- the wave in front of her. It is low in the middle.
        Draw {
            y: 880 + page.low - page.rise; width: parent.width; height: 560 + page.rise
            on: [root.tones, width]
            draw: (c, w) => {
                c.scale(w / 2560, 1); c.translate(0, -880);
                Kit.path(c, "M0 1840V990C200 940 330 1090 560 1110C780 1130 900 1190 1280 1190C1680 1190 1800 1090 2010 1060C2230 1030 2380 900 2560 930V1840Z", root.tones.rim);
                Kit.path(c, "M0 1840V1030C200 980 330 1130 560 1150C780 1170 900 1226 1280 1226C1680 1226 1800 1130 2010 1100C2230 1070 2380 944 2560 974V1840Z", root.tones.floor);
            }
        }
        Flame { visible: !root.tall; x: page.width - 530; y: (root.wrong ? 640 : 690) + page.low; scale: root.wrong ? 1 : 0.807; transformOrigin: Item.TopLeft; folder: root.pictures; mood: root.wrong ? "burning" : "calm" }
        Draw {
            visible: !root.tall
            x: page.width - 570 * k; y: 940 + page.low; width: 570 * k; height: 500
            readonly property real k: page.width / 2560
            on: [root.tones, k]
            draw: c => { c.scale(k, 1); c.translate(-1990, -940); Kit.path(c, "M1990 1440V1104C2230 1070 2380 944 2560 974V1440Z", root.tones.floor) }
        }

        // ---- the day and the song
        Item {
            y: page.low
            Big { s: root.s; x: 56; base: 1172; width: 600; font { pixelSize: 64; letterSpacing: 0.6 } text: When.date(clock.date, "dddd", false).toLowerCase() }
            Mono { s: root.s; x: 56; base: 1212; color: root.quiet; font.pixelSize: 24; text: (When.date(clock.date, "d MMMM", root.t.monthFirst) + (root.t.twelve ? ", " + When.half(clock.date, true) : "")).toLowerCase() }
            Item {
                id: song
                readonly property var p: root.player
                readonly property bool timed: !!p && p.positionSupported && p.lengthSupported && p.length > 0
                readonly property real at: timed ? Math.max(0, Math.min(1, p.position / p.length)) : 0
                function clean(text) { return (text ?? "").replace(/\s+/g, " ").slice(0, 80) }
                visible: !root.login && !!p?.trackTitle
                Timer { interval: 1000; repeat: true; running: song.visible && song.p.isPlaying; onTriggered: song.p.positionChanged() }
                Cover { x: 56; y: 1254; width: 134; height: 134; s: root.s; cover: song.p?.trackArtUrl ?? "" }
                Big { s: root.s; x: 216; base: 1290; width: 480; font { pixelSize: 32; letterSpacing: 0.5 } text: song.clean(song.p?.trackTitle) }
                Mono { s: root.s; x: 216; base: 1317; width: 480; color: root.quiet; font.pixelSize: 17; text: song.clean(song.p?.trackArtist) }
                Item {
                    visible: song.timed
                    x: 216; y: 1328; width: 424; height: 20
                    Rectangle { x: parent.width * song.at; y: 8; width: parent.width - x; height: 4; color: root.s.light ? root.s.rest : "#7c5148" }
                    Item { x: -10; width: 10 + parent.width * song.at; height: 20; clip: true; Draw { x: 10; width: 424; height: 20; pad: 10; draw: c => Kit.cord(c, [0, 10], [212, 10], [424, 10], 11) } }
                }
                Mono { visible: song.timed; s: root.s; x: 656; base: 1343; color: root.quiet; font.pixelSize: 15; text: { const at = Math.floor(song.at * (song.p?.length ?? 0)); return Math.floor(at / 60) + ":" + String(at % 60).padStart(2, "0") } }
                Row {
                    x: 216; y: 1360; spacing: 9
                    component Word: Mono { height: 28; verticalAlignment: Text.AlignVCenter; s: root.s; color: root.quiet; rightPadding: 16 }
                    Key { s: root.s; text: "f4" }
                    Word { text: song.p?.isPlaying ? "pause" : "play" }
                    Key { s: root.s; text: "f5" }
                    Word { text: "next" }
                }
            }
        }

        // ---- the password
        Item {
            id: secret
            x: page.mid; y: (root.login ? 1232 : 1262) + page.low - (root.tall ? 190 : 0)
            readonly property int many: root.wrong ? 9 : Math.min(20, root.typed)       // twenty at most: nobody can count a long password
            readonly property real start: -(many - 1) * 28 - 20
            readonly property real reach: Math.max(320, many * 28 + 80)
            Draw {
                x: -secret.reach; width: 2 * secret.reach; height: 100
                pad: 90
                on: [secret.many, root.wrong, width]
                draw: c => {
                    c.translate(secret.reach, 0);
                    for (let i = 0; i < secret.many; i++) {
                        const x = secret.start + i * 56;
                        if (!root.wrong) { i === secret.many - 1 ? Kit.shide(c, x, 4, 36, 27, 3, [Kit.C.red, "#d5341b"], "#ff9a7c") : Kit.shide(c, x, 4, 36, 27, 3); continue }
                        const paper = () => Kit.shide(c, 0, 0, 36, 27, 3, ["#b9b5b8", "#949096"], "#7c787f");
                        c.save(); c.translate(x, 4); Kit.within(c, [[-20, -10], [70, -10], [70, 30], [-20, 46]], paper); c.restore();
                        c.save(); c.translate(x, 10 + i * 17 % 26); c.translate(18, 60); c.rotate((i % 2 ? 1 : -1) * (8 + i * 3) * Math.PI / 180); c.translate(-18, -60);
                        Kit.within(c, [[-20, 50], [70, 34], [70, 100], [-20, 100]], paper); c.restore();
                    }
                    Kit.cord(c, [-secret.reach, 0], [0, 8], [secret.reach, 0], 16);
                    if (root.wrong) Kit.slash(c, -390, 62, 410, -22, 30);
                }
            }
            Rectangle { visible: !root.wrong; x: secret.many ? secret.start + secret.many * 56 + 6 : -7; y: 18; width: 15; height: 66; color: root.s.caret }
            Mono {
                mid: 0.01; base: root.login ? 110 : 156
                width: Math.min(implicitWidth, 1100)
                s: root.s
                readonly property bool loud: root.message !== "" && root.message !== "checking"
                color: loud || root.caps ? root.bad : root.quiet
                font { pixelSize: loud ? 24 : 17; bold: loud || root.caps }
                text: (loud ? root.message + (root.message === "wrong password" ? ", type it again" : "") : root.message || (root.login ? "enter logs in" : "enter opens") + (root.layout ? `, ${root.layout} keyboard` : "")).toLowerCase() + (root.caps ? ", caps lock is on" : "")
            }
        }

        // ---- what waits, and what the keys do
        Item {
            x: page.width - 2560; y: page.low
            Big { id: count; visible: !root.login && root.notices > 0; s: root.s; end: 2504; base: 1130; font { pixelSize: 96; letterSpacing: 0 } text: root.notices }
            Mono { s: root.s; end: count.visible ? count.x - 16 : 2504; base: 1096; font { pixelSize: 20; bold: true } text: root.login ? "welcome" : count.visible ? "unread" : "nothing new" }
            Mono { s: root.s; end: count.visible ? count.x - 16 : 2504; base: 1124; color: root.quiet; text: root.login ? "nobody is logged in" : "since " + When.time(root.since, root.t.twelve) }
            Repeater {
                model: root.login ? [] : [["f1", "sleep", "suspend"], ["f2", "restart", "reboot"], ["f3", "shut down", "poweroff"]]
                Item {
                    required property var modelData
                    required property int index
                    readonly property bool armed: root.power === modelData[2]
                    Key { id: cap; x: 2504 - width; y: 1218 + index * 52; s: root.s; text: modelData[0]; fill: armed ? root.s.acc : root.s.light ? "#171415" : "#f3f1ee"; ink: armed ? root.s.onRed : root.s.light ? "#fdfcf8" : "#171415" }
                    Mono { end: cap.x - 14; base: 1239 + index * 52; s: root.s; color: armed ? root.bad : root.s.light ? root.s.fg : "#f1e6e2"; font { pixelSize: 18; bold: armed } text: armed ? "again to " + modelData[1] : modelData[1] }
                }
            }
            Rectangle { id: caret; x: 2508; y: 1408; width: 11; height: 3; color: root.s.caret }
            Mono { s: root.s; end: 2504; base: 1408; font { pixelSize: 17; bold: true } text: root.user + "/index" }
        }
    }
}
