import QtQuick
import "kit.js" as Kit

// The flame: calm, awake or burning. It uses no service, so that the lock screen can have it.
Item {
    id: root
    property string mood: "calm"
    property string folder           // of the pictures
    width: 446; height: 414
    Image { id: picture; anchors.fill: parent; source: root.folder + `spirit-${root.mood}.png`; mipmap: true }
    // Without the pictures: the same flame, drawn.
    Loader {
        anchors.fill: parent
        active: picture.status === Image.Error
        sourceComponent: Draw {
            on: root.mood
            draw: c => {
                const C = Kit.C, [a, b, d] = root.mood === "burning" ? [C.red2, C.red, Kit.HOT.a] : ["#8fd3da", "#c9eef0", "#eefafa"], ink = C.black;
                const flame = "M60 250C40 300 80 380 180 392C300 406 400 350 392 270C386 230 420 220 436 176C400 196 384 190 372 160C358 120 392 90 380 30C340 60 330 100 300 110C280 70 250 70 236 20C214 70 170 90 150 130C132 120 128 100 130 76C92 110 92 160 76 190C66 206 50 200 36 190C36 220 54 226 60 250Z";
                Kit.path(c, flame, a, ink, 9, true);
                c.save(); c.translate(42, 62); c.scale(.82, .82); Kit.path(c, flame, b); c.translate(46, 56); c.scale(.76, .76); Kit.path(c, flame, d); c.restore();
                const face = [[132, 190], [150, 160], [200, 142], [262, 146], [302, 176], [314, 232], [290, 290], [222, 318], [158, 290], [130, 236]];
                Kit.poly(c, face, "#3a3a3d", ink, 10, true);
                for (const [x, l] of [[146, -30], [292, 26]]) Kit.poly(c, [[x - 14, 176], [x + 14, 168], [x + l, 60]], "#4b4a4d", ink, 7, true);
                Kit.poly(c, [[142, 226], [222, 262], [304, 222], [288, 278], [222, 306], [160, 282]], C.white);
                Kit.poly(c, [[196, 252], [222, 262], [250, 250], [240, 284], [206, 286]], C.red2);
                Kit.poly(c, [[212, 256], [222, 262], [234, 256], [228, 278], [216, 278]], ink);
            };
        }
    }
}
