.pragma library

// A small reader for sums: numbers, + - * / ^ ( ), percent and a few functions. Nothing typed is ever run as code.
const names = { pi: Math.PI, e: Math.E, tau: 2 * Math.PI };
const functions = { sqrt: Math.sqrt, sin: Math.sin, cos: Math.cos, tan: Math.tan, ln: Math.log, log: Math.log10, abs: Math.abs, round: Math.round, floor: Math.floor, ceil: Math.ceil };
const has = (table, name) => Object.prototype.hasOwnProperty.call(table, name);

// The result as text, or "" for something that is not a finished sum.
function calculate(text) {
    text = text.slice(0, 200).toLowerCase().replace(/[×·]/g, "*").replace(/÷/g, "/").replace(/−/g, "-").replace(/\*\*/g, "^").replace(/(\d),(\d)/g, "$1.$2").replace(/\s+/g, " ").trim();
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
