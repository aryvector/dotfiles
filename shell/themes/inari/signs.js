.pragma library
// The signs, 24 by 24, solid and sharp. Each is a list of layers [colour, path, width of the line or 0 for a filled one]; the
// colours are "c", the sign itself, "b", what is cut out of it, and "a", the red.
const solid = (d, c = "c") => [c, d, 0], line = (d, w = 2.6, c = "c") => [c, d, w];
const disc = (x, y, r) => `M${x - r} ${y}a${r} ${r} 0 1 0 ${2 * r} 0a${r} ${r} 0 1 0 ${-2 * r} 0Z`;
const cog = Array.from({ length: 32 }, (_, i) => { const r = i % 4 < 2 ? 11.8 : 8.6, a = (i - 0.5) * Math.PI / 16; return `${i ? "L" : "M"}${(12 + r * Math.cos(a)).toFixed(2)} ${(12 + r * Math.sin(a)).toFixed(2)}` }).join("") + "Z";
const speaker = "M0.500 8H5L11.500 2V22L5 16H0.500Z", bell = "M12 0L14 3C18 4 19.500 8 19.500 11.500V15L23 19.500H1L4.500 15V11.500C4.500 8 6 4 10 3Z", clapper = solid("M8.500 21H15.500L12 24Z", "a");
const mic = [solid("M9 2H15V13L12 16L9 13Z"), solid("M5 10V14L10 19H14L19 14V10H16.500V13L13 16.500H11L7.500 13V10ZM11 19H13V23H11Z")];
const waves = [line("M1.500 10A15 15 0 0 1 22.500 10", 3), line("M5.800 14.600A9 9 0 0 1 18.200 14.600", 3), solid("M12 15.500L15.500 19.200L12 23L8.500 19.200Z", "a")];
const sun = [solid(disc(12, 12, 5.6)), line("M12 0V4M12 20V24M0 12H4M20 12H24M3.500 3.500L6.300 6.300M17.700 17.700L20.500 20.500M20.500 3.500L17.700 6.300M6.300 17.700L3.500 20.500", 2.4)];
const cloud = "M6 19A5 5 0 0 1 5.500 9A7 7 0 0 1 18.700 9.500A4.800 4.800 0 0 1 18.500 19Z", high = "M6 15A5 5 0 0 1 5.500 5A7 7 0 0 1 18.700 5.500A4.800 4.800 0 0 1 18.500 15Z";
const all = {
    vol: [solid(speaker), line("M14.500 7.500Q18 12 14.500 16.500M18 4Q24 12 18 20", 2.6)], mute: [solid(speaker), line("M14.500 8L22.500 16M22.500 8L14.500 16", 2.8, "a")],
    mic, deaf: [...mic, line("M3 3L21 20", 2.5, "a")], light: sun, sun,
    net: waves, net2: [solid("M5.800 14.600"), waves[1], waves[2]], net1: [waves[2]], offline: [waves[0], waves[1], line("M4 22L20 3", 2.8, "a")],
    wire: [solid("M8 1H16V9H8ZM1 16H9V24H1ZM15 16H23V24H15Z"), line("M12 9V13M5 17V13H19V17", 2.4)],
    bt: [line("M5.500 7L18 17L12 21.800V2.200L18 7L5.500 17", 2.6)],
    bell: [solid(bell), clapper], quiet: [solid(bell), clapper, line("M2.500 2L22 21", 3, "a")],
    moon: [solid("M14.500 .500A11.700 11.700 0 1 0 23.500 16.500A9.500 9.500 0 0 1 14.500 .500Z")],
    eye: [solid("M0 12Q12 -2 24 12Q12 26 0 12Z"), solid(disc(12, 12, 4.8), "b"), solid(disc(12, 12, 2.4), "a")],
    lock: [solid("M3 10H21V23H3Z"), line("M7 11V7A5 5 0 0 1 17 7V11", 2.9), solid("M12 13L15 16.500L12 20L9 16.500Z", "a")],
    find: [line(disc(10, 10, 7.5), 3.2), line("M15 15L23 23", 4.4)],
    shield: [solid("M12 0L22 4V12C22 18 17 22 12 24C7 22 2 18 2 12V4Z"), solid("M12 6L16 12L12 18L8 12Z", "a")],
    off: [line("M7 5.200A9.300 9.300 0 1 0 17 5.200", 3.2), line("M12 .500V12", 3.4, "a")], power: [line("M7 5.200A9.300 9.300 0 1 0 17 5.200", 3.2), line("M12 .500V12", 3.4, "a")],
    again: [line("M19.800 7.500A9.300 9.300 0 1 0 21.300 13.500", 3), solid("M23.500 1V10.500H14Z")],
    out: [line("M11 2.500H2.500V21.500H11", 3), line("M8 12H17", 3.2, "a"), solid("M15.500 5L23.500 12L15.500 19Z", "a")],
    file: [solid("M3.500 .500H15L21 6.500V23.500H3.500Z"), line("M7.500 11H17M7.500 15H17M7.500 19H13", 1.9, "b")], note: [solid("M3.500 .500H15L21 6.500V23.500H3.500Z"), line("M7.500 11H17M7.500 15H17M7.500 19H13", 1.9, "b")],
    folder: [solid("M1 3.500H10L13 7H23V21H1Z"), line("M1 10.500H23", 1.6, "b")],
    film: [solid("M1 3H23V21H1Z"), solid("M3 5.500H5.500V8H3ZM3 10.700H5.500V13.300H3ZM3 16H5.500V18.500H3ZM18.500 5.500H21V8H18.500ZM18.500 10.700H21V13.300H18.500ZM18.500 16H21V18.500H18.500Z", "b"), solid("M9.500 7.500L16 12L9.500 16.500Z", "a")],
    tape: [solid("M7.500 3.500L22 1V16.500A4 3.300 0 1 1 18.800 13.400V6.800L10.700 8.200V19.500A4 3.300 0 1 1 7.500 16.400Z")],
    pic: [solid("M1 3H23V21H1Z"), solid("M3.500 18.500L9.500 9.500L13.500 15L16 12L20.500 18.500Z", "b"), solid(disc(17.5, 7.5, 2.3), "a")],
    cam: [solid("M8 2.500H16L18 6H23.500V21H.500V6H6Z"), solid(disc(12, 13, 5), "b"), solid(disc(12, 13, 2.3), "a")],
    prev: [solid("M21 3V21L8 12ZM3 3H6.500V21H3Z")], next: [solid("M3 3V21L16 12ZM17.500 3H21V21H17.500Z")], pause: [solid("M5 3H10V21H5ZM14 3H19V21H14Z")], play: [solid("M5 2L21 12L5 22Z")],
    tick: [line("M2.500 12.500L9 19.500L21.500 4", 3.6)], x: [line("M4 4L20 20M20 4L4 20", 3.2)], plus: [line("M12 3V21M3 12H21", 3.4)], minus: [line("M3 12H21", 3.4)],
    left: [line("M16.500 3L7 12L16.500 21", 3.4)], right: [line("M7.500 3L17 12L7.500 21", 3.4)], up: [line("M3 16.500L12 7L21 16.500", 3.4)], down: [line("M3 7.500L12 17L21 7.500", 3.4)],
    float: [line("M3 9V21H15", 2.4), line("M8.500 3H21V15.500H8.500Z", 2.4)], max: [line("M3 5H21V19H3Z", 2.6)], low: [line("M3 18H21", 2.8)],
    bin: [solid("M4 7H20L18.500 23.500H5.500Z"), solid("M2 3H8.500L10 .500H14L15.500 3H22V5.500H2Z"), line("M9.500 10.500V20M14.500 10.500V20", 1.9, "b")],
    clock: [solid(disc(12, 12, 11.5)), line("M12 5V12.500L17 15.500", 2.4, "b")],
    day: [solid("M1.500 4H22.500V23H1.500Z"), line("M7 0.500V6M17 0.500V6", 2.6), line("M1.500 9.500H22.500", 1.7, "b"), solid("M13 13H18.500V18.500H13Z", "a")],
    chip: [solid("M4.500 4.500H19.500V19.500H4.500Z"), line("M8.500 0V5M15.500 0V5M8.500 19V24M15.500 19V24M0 8.500H5M0 15.500H5M19 8.500H24M19 15.500H24", 2.2), solid("M8.500 8.500H15.500V15.500H8.500Z", "b"), solid("M10.500 10.500H13.500V13.500H10.500Z", "a")],
    card: [solid("M3 5H24V18H3Z"), line("M1.500 1.500V22.500", 2.4), solid(disc(9, 11.5, 4) + disc(18, 11.5, 4), "b"), solid(disc(9, 11.5, 1.5) + disc(18, 11.5, 1.5), "a")],
    memory: [solid("M0 5.500H24V15H0Z"), line("M3 15V20M7.500 15V20M12 15V20M16.500 15V20M21 15V20", 2.3), solid("M3.500 8H8V12.500H3.500ZM9.800 8H14.300V12.500H9.800ZM16 8H20.500V12.500H16Z", "b")],
    disk: [solid("M3 1H21V23H3Z"), solid(disc(12, 10, 6.2), "b"), solid(disc(12, 10, 2)), line("M14.500 19.500H19", 2.2, "a")],
    heat: [solid("M9 1H15V13A6 6 0 1 1 9 13Z"), solid("M11 7H13V14.500A3.500 3.500 0 1 1 11 14.500Z", "a")],
    bolt: [solid("M14.500 0L3 14H11L9 24L21 9.500H13Z")],
    gear: [solid(cog), solid(disc(12, 12, 3.8), "b")],
    rec: [solid(disc(12, 12, 11)), solid(disc(12, 12, 6.8), "b"), solid(disc(12, 12, 4.8), "a")],
    mail: [solid("M1 4H23V20H1Z"), line("M1 5L12 14L23 5", 2.2, "b")],
    drop: [solid("M12 0C16 7 20.500 11 20.500 16A8.500 8 0 0 1 3.500 16C3.500 11 8 7 12 0Z"), line("M8 16A4.500 4 0 0 0 12 20", 2, "b")],
    wind: [line("M1 9H15.500A3.500 3.500 0 1 0 12.500 4M1 14H19.500A3.200 3.200 0 1 1 16.800 19.500M1 19H11", 2.6)],
    cloud: [solid(cloud)], fog: [solid(high), line("M3 18.500H21M6 22.500H18", 2.2)], rain: [solid(high), line("M7.500 17L5 23M13 17L10.500 23M18.500 17L16 23", 2.4, "a")], snow: [solid(high), solid(disc(6, 20, 1.8) + disc(12, 21, 1.8) + disc(18, 20, 1.8), "a")], storm: [solid(high), solid("M14 13L8 20H12L10 24.500L17 17.500H13Z", "a")],
    user: [solid(disc(12, 6.5, 6)), solid("M0.500 24L4 15.500L8 14L12 18L16 14L20 15.500L23.500 24Z")],
    code: [line("M8.500 4.500L2.200 12L8.500 19.500M15.500 4.500L21.800 12L15.500 19.500", 3.2), line("M14.200 2L9.800 22", 2.4, "a")],
    term: [solid("M1 3H23V21H1Z"), line("M5 7.500L10 12L5 16.500", 2.4, "b"), line("M12 16.500H19", 2.4, "a")],
    globe: [solid(disc(12, 12, 11.5)), line("M0 12H24M12 0C5.500 7 5.500 17 12 24M12 0C18.500 7 18.500 17 12 24", 1.7, "b")],
    sheet: [solid("M1 2.500H23V21.500H1Z"), line("M1 8.800H23M1 15.200H23M8.500 8.800V21.500M16 8.800V21.500", 1.7, "b")],
    sum: [solid("M3 .500H21V23.500H3Z"), solid("M6 3.500H18V8H6Z", "b"), solid("M6 11H9V14H6ZM10.500 11H13.500V14H10.500ZM6 16.500H9V19.500H6ZM10.500 16.500H13.500V19.500H10.500Z", "b"), solid("M15 11H18V19.500H15Z", "a")],
    pin: [solid("M7 1H17V4L15.500 5V10L20 14V16.500H4V14L8.500 10V5L7 4Z"), line("M12 16V24", 2.4, "a")],
    clip: [solid("M3 3H21V23.500H3Z"), solid("M8 .500H16V6H8Z", "a"), line("M7 11H17M7 15.500H17M7 20H13", 1.8, "b")],
    pad: [solid("M5 6H19L23 18L18 19L15 15H9L6 19L1 18Z"), line("M8 8V13M5.500 10.500H10.500", 1.8, "b"), solid("M16 8.500L18 10.500L16 12.500L14 10.500Z", "a")],
    key: [line(disc(6.5, 12, 4.8), 3), line("M11 12H23.500M18 12V17.500M22 12V16", 3)],
    face: [solid("M1 1L7 5H17L23 1L22 14L12 23L2 14Z"), solid("M5.500 11L10.500 13L8.500 15ZM18.500 11L13.500 13L15.500 15Z", "a")],
    cup: [solid("M2 6H18V15L14.500 20H5.500L2 15Z"), line("M18 8H22V14H17", 2.4), line("M2 23H18", 2.2, "a")],
    phones: [line("M3 15V12A9 9 0 0 1 21 12V15", 3), solid("M0.500 13H7V22H3ZM23.500 13H17V22H21Z", "a")],
};
