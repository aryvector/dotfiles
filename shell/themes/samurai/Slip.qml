import QtQuick
import "kit.js" as Kit

// A piece of paper, by day and by night. `head`: the red edge above, `fold`: its lower corner is turned up.
Draw {
    id: root
    property bool head: true
    property bool fold: false
    property bool lit: false         // it has the keys
    pad: 14
    on: [head, fold, lit, width, height]
    draw: (c, w, h) => {
        const p = root.fold ? [[5, 0], [w, 10], [w - 8, h], [34, h - 6], [0, h - 38]] : [[5, 0], [w, 6], [w - 7, h], [0, h - 5]];
        Kit.poly(c, p, root.lit ? Kit.C.gold : Kit.C.black, root.lit ? Kit.C.gold : Kit.C.black, root.lit ? 13 : 11);
        Kit.poly(c, p, "#f7f4ee");
        Kit.within(c, p, () => {
            Kit.poly(c, [[w - 56, -5], [w + 9, -5], [w + 9, h + 9], [w - 88, h + 9]], "#e9e5df");
            if (root.head) Kit.poly(c, [[0, -6], [w + 4, -6], [w + 4, root.fold ? 23 : 19], [0, 13]], Kit.C.red);
        });
        if (root.fold) Kit.poly(c, [[0, h - 38], [40, h - 45], [34, h - 6]], "#aaa6ae");
    }
}
