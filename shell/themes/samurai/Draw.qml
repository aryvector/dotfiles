import QtQuick

// A drawing out of kit.js in the size of this item. It may reach `pad` over its edges. `on` holds everything it depends on: when that
// changes it is drawn again, and only then.
Item {
    id: root
    property var draw: null        // (context, width, height)
    property var on: null
    property real pad: 0
    readonly property real k: Math.max(1, Screen.height / 1440)       // sharp on a screen with more pixels
    onOnChanged: sheet.requestPaint()
    Canvas {
        id: sheet
        x: -root.pad; y: -root.pad
        width: Math.ceil((root.width + 2 * root.pad) * root.k); height: Math.ceil((root.height + 2 * root.pad) * root.k)
        scale: 1 / root.k
        transformOrigin: Item.TopLeft
        onPaint: {
            const c = getContext("2d");
            c.reset();
            if (!root.draw || root.width <= 0 || root.height <= 0) return;
            c.scale(root.k, root.k);
            c.translate(root.pad, root.pad);
            root.draw(c, root.width, root.height);
        }
    }
}
