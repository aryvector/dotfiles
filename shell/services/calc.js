.pragma library

// A small reader for sums: numbers, + - * / ^ ( ), percent and a few functions. Nothing typed is ever run as code.
const names = { pi: Math.PI, e: Math.E, tau: 2 * Math.PI };
const functions = { sqrt: Math.sqrt, sin: Math.sin, cos: Math.cos, tan: Math.tan, ln: Math.log, log: Math.log10, abs: Math.abs, round: Math.round, floor: Math.floor, ceil: Math.ceil };
// How many of the first of its line each one is. Pints and gallons are the British ones, mb and gb count in thousands.
const units = [
    { m: 1, mm: 0.001, cm: 0.01, km: 1000, in: 0.0254, ft: 0.3048, yd: 0.9144, mi: 1609.344 },
    { kg: 1, mg: 1e-6, g: 0.001, t: 1000, oz: 0.028349523125, lb: 0.45359237, st: 6.35029318 },
    { l: 1, ml: 0.001, cl: 0.01, tsp: 0.005, tbsp: 0.015, pt: 0.56826125, gal: 4.54609 },
    { "m/s": 1, "km/h": 1 / 3.6, mph: 0.44704, kn: 1852 / 3600 },
    { b: 1, kb: 1e3, mb: 1e6, gb: 1e9, tb: 1e12, kib: 1024, mib: 1048576, gib: 1073741824, tib: 1099511627776 },
    { s: 1, ms: 0.001, min: 60, h: 3600, d: 86400, wk: 604800, yr: 31557600 },
    { m2: 1, cm2: 0.0001, km2: 1e6, ha: 1e4, acre: 4046.8564224, ft2: 0.09290304 },
    { kcal: 1, cal: 0.001, kj: 1 / 4.184, wh: 3.6 / 4.184, kwh: 3600 / 4.184 },
    { c: 1, f: 1, k: 1 }
];
const others = { metre: "m", meter: "m", millimetre: "mm", millimeter: "mm", centimetre: "cm", centimeter: "cm", kilometre: "km", kilometer: "km", inch: "in", inche: "in", foot: "ft", feet: "ft", yard: "yd", mile: "mi",
    gram: "g", kilo: "kg", kilogram: "kg", tonne: "t", ton: "t", ounce: "oz", pound: "lb", stone: "st", litre: "l", liter: "l", pint: "pt", gallon: "gal", kmh: "km/h", kph: "km/h", knot: "kn", byte: "b",
    sec: "s", second: "s", minute: "min", hour: "h", day: "d", week: "wk", year: "yr", hectare: "ha", sqm: "m2", sqft: "ft2", celsius: "c", centigrade: "c", fahrenheit: "f", kelvin: "k" };
const has = (table, name) => Object.prototype.hasOwnProperty.call(table, name);

function unit(word) {
    word = word.replace(/^°/, "").replace("²", "2");
    for (const name of [word, word.replace(/s$/, "")]) {
        const known = has(others, name) ? others[name] : name, kind = units.find(kind => has(kind, known));
        if (kind) return { name: known, kind, size: kind[known] };
    }
    return null;
}
// "5 miles in km" as "8.04672 km", or "" for anything else.
function convert(text) {
    const [, much, word, wanted] = /^([-+(.\d].*?) ?(°?[a-z][a-z\/]*[2²]?) (?:in|to|as) (°?[a-z][a-z\/]*[2²]?)$/.exec(text) ?? [];
    const from = unit(word ?? ""), to = unit(wanted ?? ""), many = from && to && from.kind === to.kind ? calculate(much) : "";
    if (!many) return "";
    const warm = { c: [1, 273.15], f: [5 / 9, 459.67 * 5 / 9], k: [1, 0] }, a = warm[from.name], b = warm[to.name];
    const value = a ? (many * a[0] + a[1] - b[1]) / b[0] : many * from.size / to.size;
    return Number(value.toPrecision(8)) + " " + to.name;
}

// The result as text, or "" for something that is not a finished sum.
function calculate(text) {
    text = text.slice(0, 200).toLowerCase().replace(/[×·]/g, "*").replace(/÷/g, "/").replace(/−/g, "-").replace(/\*\*/g, "^").replace(/(\d),(\d)/g, "$1.$2").replace(/\s+/g, " ").trim();
    const converted = convert(text);
    if (converted) return converted;
    const tokens = text.match(/(\d+\.?\d*|\.\d+)(e[+-]?\d+)?|[a-z]+|[-+*\/^%()]|\S/g) ?? [];
    let at = 0, percent = false;
    const next = token => tokens[at] === token && ++at > 0;

    function atom() {
        const token = tokens[at++] ?? "";
        let value = NaN;
        if (/^[\d.]/.test(token)) value = Number(token);
        else if (token === "(") { value = sum(); if (!next(")")) value = NaN }
        else if (has(names, token)) value = names[token];
        else if (has(functions, token) && next("(")) { value = functions[token](sum()); if (!next(")")) value = NaN }
        percent = false;
        while (next("%")) { value /= 100; percent = true }
        return value;
    }
    function power() {
        const base = atom();
        return next("^") ? Math.pow(base, signed()) : base;
    }
    function signed() { return next("-") ? -signed() : next("+") ? signed() : power() }
    function product() {
        let value = signed();
        for (;;) {
            if (next("*")) value *= signed();
            else if (next("/")) value /= signed();
            else if (/^[a-z(]/.test(tokens[at] ?? "")) value *= power();   // 2pi, 2(3+4)
            else return value;
            percent = false;
        }
    }
    function sum() {
        let value = product();
        for (;;) {
            const sign = next("+") ? 1 : next("-") ? -1 : 0;
            if (!sign) return value;
            const part = product();
            value += sign * (percent ? value * part : part);               // 200 + 10% is 220
            percent = false;
        }
    }
    const value = sum();
    return at === tokens.length && Number.isFinite(value) ? String(Number(value.toPrecision(12))) : "";
}
