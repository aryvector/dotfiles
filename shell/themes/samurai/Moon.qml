import QtQuick
import "kit.js" as Kit
import "sword.js" as Sword

// Instead of her where the pictures are missing: the sword before a moon.
Draw {
    required property var s
    property color ground: s.bg       // the cut through the moon
    property real middle: 1010        // of the moon
    width: 1756; height: 1396
    on: [s, ground, middle]
    draw: c => {
        const C = Kit.C;
        c.beginPath(); c.arc(middle, 560, 440, 0, 7); Kit.finish(c, C.teal, C.black, 14, true);
        c.save();
        c.beginPath(); c.arc(middle, 560, 440, 0, 7); c.clip();
        c.beginPath(); c.arc(middle - 150, 440, 440, 0, 7); c.fillStyle = "#4d868e"; c.fill();
        Kit.dry(c, middle - 410, 300, 800, 600, C.teal2, 26, 22);
        c.restore();
        Kit.blade(c, 1560, 60, 420, 940, 34, -20, String(ground));
        Kit.claw(c, 1700, 1010, 640, 1220, 90, 60); Kit.claw(c, 1720, 1190, 900, 1340, 60, 40, Kit.SEAS);
        c.save(); c.scale(2.5, 2.5);
        Sword.sword(c, Sword.arc(196, 296, 22.5, 1900), 400, 0, false);
        c.restore();
    }
}
