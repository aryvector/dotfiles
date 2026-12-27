#!/usr/bin/env node
// Draws what is sewn in this theme: node draw.mjs <a browser, such as brave or chromium> [name ...]. Every picture of art/ is
// an svg here, once for the day and once for the night; the browser is needed for the filters, which make cloth of them.
// Then pack.py makes the files small.
import { spawn } from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const out = path.join(path.dirname(fileURLToPath(import.meta.url)), 'art');
const LOOKS = {
  day: { fur: ['#cfe5f0', '#a9ccdd', '#82adc4'], furDeep: '#5b8aab', furHi: '#f3fbff', belly: ['#ffffff', '#f4f3fa', '#dfe3f0'], bellyDeep: '#a9b4d0', line: '#3b3048', blush: '#ff9d92', pink: ['#ffe3e6', '#fbbfca', '#ee9db0'], pinkDeep: '#c76a85', navy: ['#66759d', '#465378', '#323c5c'], navyDeep: '#20264a', mouth: ['#e0638a', '#a52a4d'], tongue: '#ff9fb0', sand: ['#fff0d6', '#ffd9a8', '#f4b97e'], sandDeep: '#c57f43', spots: ['#f0889f', '#c96f3d', '#5f86a3', '#c0506e'], cloud: ['#ffffff', '#fbf9ff', '#dfe6f3'] },
  night: { fur: ['#93b2cf', '#6f93b6', '#4c6d96'], furDeep: '#2d4673', furHi: '#cfe0f2', belly: ['#f3e9f2', '#d9cfe4', '#b3a8cc'], bellyDeep: '#776a9e', line: '#1f1530', blush: '#ff8a7c', pink: ['#f0b4c1', '#d1849b', '#a85d7c'], pinkDeep: '#6e3459', navy: ['#5a659c', '#3b4478', '#272d58'], navyDeep: '#161a3c', mouth: ['#c04a74', '#6f1d40'], tongue: '#e07f98', sand: ['#f3d2ab', '#dba878', '#b17a58'], sandDeep: '#74452f', spots: ['#c5627f', '#8f4a2c', '#36567f', '#8a3558'], cloud: ['#8a75a6', '#6f5b8f', '#524173'] },
};
let P;
const grad = (id, [a, b, c], x = 0) => `<linearGradient id="${id}" x1="${x}" y1="0" x2="${x ? 0 : 0.12}" y2="1"><stop offset="0" stop-color="${a}"/><stop offset=".38" stop-color="${b}"/><stop offset="1" stop-color="${c ?? b}"/></linearGradient>`;
const defs = () => `<defs>${['fur', 'belly', 'pink', 'navy', 'sand', 'cloud'].map(n => grad(n, P[n])).join('')}
<radialGradient id="blush"><stop offset="0" stop-color="${P.blush}" stop-opacity=".95"/><stop offset=".45" stop-color="${P.blush}" stop-opacity=".6"/><stop offset="1" stop-color="${P.blush}" stop-opacity="0"/></radialGradient>
<radialGradient id="mouth" cx=".5" cy=".62" r=".7"><stop offset="0" stop-color="${P.mouth[0]}"/><stop offset="1" stop-color="${P.mouth[1]}"/></radialGradient>
${[2, 4, 7, 12, 22, 40].map(n => `<filter id="b${n}" x="-.6" y="-.6" width="2.2" height="2.2"><feGaussianBlur stdDeviation="${n}"/></filter>`).join('')}
<filter id="fuzz" x="0" y="0" width="1" height="1"><feTurbulence type="fractalNoise" baseFrequency=".09 .34" numOctaves="3" seed="8" result="n"/><feColorMatrix in="n" values="0 0 0 0 1  0 0 0 0 1  0 0 0 0 1  0 0 0 1.5 -.62"/><feComposite in2="SourceAlpha" operator="in"/></filter>
<filter id="nap" x="0" y="0" width="1" height="1"><feTurbulence type="fractalNoise" baseFrequency=".5 .5" numOctaves="2" seed="3" result="n"/><feColorMatrix in="n" values="0 0 0 0 .2  0 0 0 0 .22  0 0 0 0 .4  0 0 0 1.1 -.5"/><feComposite in2="SourceAlpha" operator="in"/></filter></defs>`;
let ids = 0;
// A piece of cloth: its colour, light from the upper left, a soft shadow at the lower right, the nap, what lies on it, the line.
const cloth = (d, { fill = 'fur', deep = P[fill + 'Deep'] ?? P.furDeep, hi = '#fff', w = 5, k = 1, on = '', line = true, fuzz = .22, glow = .75, extra = '' } = {}) => {
  const id = 'c' + ids++;
  return `<clipPath id="${id}"><path d="${d}"/></clipPath><path d="${d}" fill="url(#${fill})"/><g clip-path="url(#${id})">
<path d="${d}" fill="none" stroke="${deep}" stroke-width="${26 * k}" opacity=".5" transform="translate(${-5 * k} ${-8 * k})" filter="url(#b${k > 1.6 ? 22 : k > .8 ? 12 : 7})"/>
<path d="${d}" fill="none" stroke="${hi}" stroke-width="${13 * k}" opacity="${glow}" transform="translate(${4 * k} ${5 * k})" filter="url(#b${k > 1.6 ? 12 : k > .8 ? 7 : 4})"/>
${on}<path d="${d}" fill="#fff" filter="url(#fuzz)" opacity="${fuzz}"/>${k < 3 ? `<path d="${d}" fill="#fff" filter="url(#nap)" opacity="${fuzz * .7}"/>` : ''}</g>${extra}${line ? `<path d="${d}" fill="none" stroke="${P.line}" stroke-width="${w}" stroke-linejoin="round" stroke-linecap="round"/>` : ''}`;
};
const ink = (d, w = 4, more = '') => `<path d="${d}" fill="none" stroke="${P.line}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round" ${more}/>`;
const seam = (d, c = '#fff', w = 3, o = .75) => `<path d="${d}" fill="none" stroke="${c}" stroke-width="${w}" stroke-dasharray="${w * 3} ${w * 2.4}" stroke-linecap="round" opacity="${o}"/>`;
const soft = (d, c, o = .5, b = 7) => `<path d="${d}" fill="${c}" opacity="${o}" filter="url(#b${b})"/>`;
const blush = (x, y, r, ry = r * .8) => `<ellipse cx="${x}" cy="${y}" rx="${r}" ry="${ry}" fill="url(#blush)"/>`;
// Short strokes of fur at an edge, as on the tips of the fins.
const tufts = (list, c, w = 3) => list.map(([x, y, a, l]) => `<path d="M${x} ${y}q${l * .5 * Math.cos(a) - l * .16 * Math.sin(a)} ${l * .5 * Math.sin(a) + l * .16 * Math.cos(a)} ${l * Math.cos(a)} ${l * Math.sin(a)}" stroke="${c}" stroke-width="${w}" fill="none" stroke-linecap="round" opacity=".8"/>`).join('');

const art = {};
// ---- the shark that gets longer: the ends of this one stay, its middle is pulled. Fin apart, it swims along at its own place.
art.long = [420, 118, 3, () => {
  const W = 420, body = `M26 62C50 34 80 28 120 28H${W - 60}C${W - 24} 28 ${W - 3} 42 ${W - 3} 62S${W - 26} 98 ${W - 64} 98H120C80 98 50 88 26 62z`;
  return cloth('M30 56C16 48 7 31 5 14c17 3 31 13 38 27z', { k: .5, w: 4.5, on: tufts([[14, 24, .9, 12], [20, 22, .9, 14]], P.furHi, 2) }) + cloth('M31 65C18 72 9 84 7 98c16 0 28-8 36-21z', { k: .5, w: 4.5 })
    + cloth(`M${W - 172} 94q-5 21-28 25 1-17 7-27z`, { k: .4, w: 4.5 })
    + cloth(body, { k: .7, w: 5, on: `<path d="M44 75C70 69 100 71 130 73H${W - 100}C${W - 62} 73 ${W - 54} 52 ${W - 24} 49 ${W} 47 ${W + 8} 56 ${W + 4} 110H60z" fill="url(#belly)"/>${soft(`M40 92C80 100 110 96 130 96H${W}V120H40z`, P.bellyDeep, .7, 4)}${ink(`M46 75C72 69 100 71 130 73H${W - 100}C${W - 62} 73 ${W - 54} 52 ${W - 24} 49`, 2, 'opacity=".28"')}<path d="M112 38H${W - 96}" stroke="${P.furHi}" stroke-width="6" stroke-linecap="round" opacity=".85"/><circle cx="${W - 82}" cy="38" r="3.4" fill="${P.furHi}"/>${ink(`M${W - 118} 46q-7 9 0 19M${W - 130} 48q-6 8 0 16`, 3, 'opacity=".45"')}` })
    + blush(W - 76, 66, 21, 15) + ink(`M${W - 73} 57l15-9`, 6.5) + `<path d="M${W - 28} 68l4 8 6-6z" fill="#fff" stroke="${P.line}" stroke-width="2.6" stroke-linejoin="round"/>` + ink(`M${W - 34} 66q8 8 14 0q6 7 13 1`, 3.8);
}];
art.back = [84, 46, 3, () => cloth('M4 44Q34 6 78 5Q66 22 76 44z', { k: .5, w: 5, on: tufts([[56, 12, 2.4, 14], [48, 20, 2.3, 14], [62, 20, 2.2, 12]], P.furHi, 2.4) })];
// ---- a fin that looks out of the water, for the bar and the switches
art.fin = [104, 92, 3, () => cloth('M7 98C20 48 48 13 89 6C79 35 83 66 98 98z', { k: .85, w: 8, on: `${soft('M60 100C58 60 66 30 90 6L110 100z', P.furDeep, .5)}<path d="M31 70C41 46 54 30 70 22" stroke="${P.furHi}" stroke-width="6.500" fill="none" stroke-linecap="round" opacity=".9"/>${tufts([[72, 22, 2.2, 13], [74, 32, 2.1, 13]], P.furHi, 2.5)}` })];
// ---- garden eels: one for each meter, they come up out of the edge of the screen
const eel = (fill, deep, spot, turn) => () => {
  const d = 'M24 420C30 330 14 250 20 180C24 130 16 96 20 66C22 30 48 10 78 14C104 18 118 38 114 56C110 72 92 76 82 74C76 100 82 130 80 180C78 250 92 330 86 420z';
  const dots = [[44, 116, 9], [64, 142, 7], [40, 168, 8], [62, 196, 10], [42, 226, 7], [66, 252, 8], [44, 284, 10], [68, 312, 8], [48, 344, 9], [70, 372, 8]];
  return `<g ${turn ? 'transform="translate(132 0) scale(-1 1)"' : ''}>` + cloth(d, { fill, deep, k: .8, w: 5.5, on: `${dots.map(([x, y, r]) => `<circle cx="${x}" cy="${y}" r="${r}" fill="${spot}" opacity=".9"/><circle cx="${x - 2}" cy="${y - 2}" r="${r * .45}" fill="#fff" opacity=".22"/>`).join('')}${soft('M66 420C74 330 62 250 66 180S62 96 84 70L130 90V420z', deep, .55)}<path d="M34 60C38 38 50 27 66 25" stroke="#fff" stroke-width="7" fill="none" stroke-linecap="round" opacity=".7"/>` })
    + cloth('M36 88C20 92 10 106 12 118C24 118 36 112 42 102z', { fill, deep, k: .4, w: 4.5 })
    + blush(66, 60, 15, 12) + `<ellipse cx="76" cy="38" rx="7.500" ry="9" fill="${P.line}"/><circle cx="79" cy="34.500" r="3" fill="#fff"/><circle cx="73.500" cy="42" r="1.600" fill="#fff" opacity=".8"/>` + ink('M110 55q-7 6-14-1q-4 5-9 2', 3.6) + '</g>';
};
art['eel-cpu'] = [132, 420, 2, () => eel('belly', P.bellyDeep, P.spots[0])()];
art['eel-gpu'] = [132, 420, 2, () => eel('sand', P.sandDeep, P.spots[1])()];
art['eel-memory'] = [132, 420, 2, () => eel('fur', P.furDeep, P.spots[2])()];
art['eel-disk'] = [132, 420, 2, () => eel('pink', P.pinkDeep, P.spots[3])()];
// ---- the small whale that lives here
art.whale = [300, 290, 2, asleep => {
  const body = 'M66 96C84 44 146 22 196 38C252 56 276 112 268 168C260 226 208 252 152 250C104 248 70 232 52 196C44 178 52 136 66 96z';
  return cloth('M58 214C40 220 22 214 12 198C4 184 10 166 26 164C40 162 48 172 52 182C46 194 48 206 58 214z', { k: .6, w: 5.5 }) + cloth('M62 200C46 204 30 214 28 232C28 250 46 258 58 248C70 238 72 220 70 206z', { k: .6, w: 5.5 })
    + cloth('M112 238C108 256 112 274 122 276C134 278 138 262 138 248z', { fill: 'belly', k: .4, w: 5 }) + cloth('M182 246C182 262 188 276 198 274C208 272 210 254 206 238z', { fill: 'belly', k: .4, w: 5 })
    + cloth(body, { k: 1.2, w: 6, on: `<path d="M96 262C74 214 92 138 122 116C152 98 206 98 232 112C256 128 262 190 230 262z" fill="url(#belly)"/>${soft('M90 250C130 268 220 262 262 190L290 280H80z', P.bellyDeep, .7, 12)}<path d="M96 88C108 66 126 54 144 50" stroke="${P.furHi}" stroke-width="12" fill="none" stroke-linecap="round" opacity=".9"/><circle cx="84" cy="112" r="6" fill="${P.furHi}" opacity=".9"/>${ink('M74 152q14 16 6 34M90 146q12 14 6 30', 4, 'opacity=".5"')}` })
    + cloth('M262 150C280 146 294 158 290 172C286 184 268 190 254 184z', { k: .45, w: 5.5 })
    + blush(126, 146, 24, 18) + blush(240, 142, 22, 17)
    + (asleep ? ink('M134 118q12 13 26 1M206 114q12 12 26 0', 6) : '') + (asleep ? [] : [[146, 116], [218, 112]]).map(([x, y]) => `<ellipse cx="${x}" cy="${y}" rx="11.500" ry="14" fill="${P.line}"/><circle cx="${x + 4}" cy="${y - 5}" r="4.500" fill="#fff"/><circle cx="${x - 4}" cy="${y + 6}" r="2.200" fill="#fff" opacity=".8"/>`).join('')
    + `<path d="M164 128Q183 138 202 126Q204 158 184 162Q164 160 164 128z" fill="${P.mouth[1]}" stroke="${P.line}" stroke-width="4.500" stroke-linejoin="round"/><path d="M172 152Q184 142 197 150Q192 161 184 161Q176 160 172 152z" fill="${P.tongue}"/><path d="M174 131l6 9 6-8z" fill="#fff"/>`
    + bow(104, 44, .3, -24, 'pink');
}];
// ---- bows
function bow(x, y, s, turn, fill) {
  const deep = P[fill + 'Deep'];
  return `<g transform="translate(${x} ${y}) rotate(${turn}) scale(${s})">` + cloth('M-14 18C-46 70-78 120-104 138C-96 154-66 164-44 156C-22 120-4 70 6 26z', { fill, k: 1, w: 7, on: soft('M-14 10C-30 60-50 110-60 160L-120 150z', deep, .5) }) + cloth('M14 18C40 66 74 112 104 128C98 146 70 160 46 154C26 118 6 70-4 26z', { fill, k: 1, w: 7, on: soft('M0 20C40 60 80 110 110 124L60 80z', deep, .6) })
    + cloth('M-16-18C-60-70-120-92-166-84C-184-50-186 26-164 70C-118 68-60 48-16 20z', { fill, k: 1.3, w: 7, on: `${soft('M-20 0C-60-20-100-20-130-6C-100 20-60 30-20 16z', deep, .75)}${soft('M-170 74C-120 60-60 44-14 24L-20 80z', deep, .6)}${ink('M-24-8C-54-22-80-24-104-16M-24 8C-50 20-70 24-92 22', 5, 'opacity=".55"')}<path d="M-150-62C-130-68-108-62-92-52" stroke="#fff" stroke-width="9" stroke-linecap="round" fill="none" opacity=".45"/>` })
    + cloth('M16-18C60-70 120-92 166-84C184-50 186 26 164 70C118 68 60 48 16 20z', { fill, k: 1.3, w: 7, on: `${soft('M20 0C60-20 100-20 130-6C100 20 60 30 20 16z', deep, .75)}${soft('M170-80C190-20 180 40 160 74L120 70C160 20 150-40 140-84z', deep, .6)}${ink('M24-8C54-22 80-24 104-16M24 8C50 20 70 24 92 22', 5, 'opacity=".55"')}<path d="M66-54C88-68 112-74 132-72" stroke="#fff" stroke-width="9" stroke-linecap="round" fill="none" opacity=".45"/>` })
    + cloth('M-24-24C-10-32 10-32 24-24C30-8 30 10 24 26C10 32-10 32-24 26C-30 10-30-8-24-24z', { fill, k: .7, w: 7, on: ink('M-8-20C-12-6-12 8-8 20M10-18C12-6 12 6 10 16', 4, 'opacity=".4"') }) + '</g>';
}
art['bow-navy'] = [400, 280, 1, () => bow(200, 106, 1, -7, 'navy')];
art['bow-pink'] = [400, 280, 1, () => bow(200, 106, 1, 4, 'pink')];
// ---- the weather lives on a cloud of wadding
art.cloud = [560, 272, 2, () => cloth('M96 242C24 242-2 166 56 132C44 72 114 36 168 64C210 4 320 0 358 62C424 36 482 72 474 126C548 136 560 232 474 242C344 250 224 250 96 242z', { fill: 'cloud', deep: P === LOOKS.day ? '#9fb1d0' : '#33265a', k: 1.5, w: 6, fuzz: .3, on: `${ink('M58 132C74 128 88 132 98 140M358 62C346 66 338 74 334 84M474 126C462 124 452 128 446 134', 4, 'opacity=".35"')}` })];
// ---- what looks out from behind a floating window: its tail, the fin on its back and the one at its side
art['win-tail'] = [130, 190, 2, () => cloth('M4 82C44 74 70 44 74 6C112 36 118 78 96 100C120 126 122 160 94 186C86 150 56 122 4 116z', { k: 1.2, w: 7, on: `${tufts([[84, 30, 1.9, 18], [92, 46, 2, 18], [88, 160, 4, 16], [92, 142, 4.1, 16]], P.furHi)}${soft('M0 104C50 110 90 90 110 70L130 190H0z', P.furDeep, .4, 12)}` })];
art['win-back'] = [190, 90, 2, () => cloth('M8 100C34 44 96 12 176 8C150 34 158 66 184 100z', { k: 1.2, w: 7, on: `<path d="M50 74C76 46 106 32 134 26" stroke="${P.furHi}" stroke-width="8" fill="none" stroke-linecap="round" opacity=".8"/>${tufts([[140, 26, 2.3, 18], [146, 40, 2.2, 18]], P.furHi)}` })];
art['win-side'] = [96, 130, 2, () => cloth('M104 8C62 22 14 72 8 118C42 120 82 98 104 70z', { k: 1, w: 7, on: tufts([[24, 104, -.8, 18], [34, 92, -.8, 18]], P.furHi) })];

// ---- the shark and the whale alone, for a room without the picture. Same place and size as in the picture.
art.toys = [1981, 1434, 1, () => {
  const body = 'M700 1130C700 900 960 700 1230 580C1470 470 1740 372 1880 520C1996 650 1970 960 1880 1170C1780 1400 1520 1500 1240 1490C930 1480 700 1370 700 1130z';
  const face = `${blush(1560, 770, 105, 84)}${ink('M1552 700l88-86', 17)}<path d="M1772 706l16 34 24-28z" fill="#fff" stroke="${P.line}" stroke-width="7" stroke-linejoin="round"/>${ink('M1728 678q38 44 76 2q28 36 74 4', 11)}`;
  return cloth('M760 1010C600 960 500 860 470 700C640 720 800 800 890 920z', { k: 2.4, w: 9 })
    + cloth('M1000 690C960 560 990 450 1090 350C1150 440 1230 500 1330 540z', { k: 2.4, w: 9, on: tufts([[1080, 400, 1.7, 46], [1104, 430, 1.700, 46], [1126, 470, 1.700, 40]], P.furHi, 6) })
    + cloth(body, { k: 4, w: 10, fuzz: .3, on: `<path d="M1985 560C1840 520 1716 640 1700 820C1690 1010 1660 1260 1400 1560H2000z" fill="url(#belly)"/>${soft('M1240 1500C1560 1470 1820 1330 1960 960L2000 1560H1240z', P.bellyDeep, .7, 40)}<path d="M1300 604C1450 540 1590 486 1700 486" stroke="${P.furHi}" stroke-width="26" fill="none" stroke-linecap="round" opacity=".7"/>${ink('M1390 700q-60 70-16 160M1300 740q-54 66-14 148', 11, 'opacity=".4"')}` })
    + face + cloth('M1640 1130C1800 1130 1930 1220 1960 1390C1820 1420 1680 1370 1590 1270z', { k: 2.2, w: 9, on: tufts([[1910, 1340, 3.900, 50], [1880, 1370, 3.900, 50]], P.furHi, 6) })
    + `<g transform="translate(20 430) scale(3.02)">${art.whale[3](P === LOOKS.night)}</g>`;
}];

// ---- the launcher: the shark opens its mouth
art.mouth = [900, 1290, 1, () => {
  const body = 'M440 66C660 40 850 180 858 440 866 620 872 860 850 1010 826 1180 640 1250 440 1250S52 1180 30 1010C8 860 14 620 22 440 30 180 220 40 440 66z';
  const mouth = 'M130 372Q440 336 750 372C790 480 800 860 770 980 742 1090 600 1140 440 1140S138 1090 110 980C80 860 90 480 130 372z';
  const y = x => { const t = (x - 130) / 620; return 374 - 72 * t * (1 - t); }, w = 572 / 9;
  const teeth = [...Array(9)].map((_, i) => { const a = 154 + i * w, b = a + w; return `<path d="M${a} ${y(a)}Q${(a + b) / 2 - 2} ${y((a + b) / 2) + 62} ${b} ${y(b)}" fill="#fdfbff" stroke="${P.line}" stroke-width="5" stroke-linejoin="round"/>`; }).join('');
  return `<path d="${body}" transform="translate(0 14)" fill="${P === LOOKS.day ? '#a53c5a' : '#1c0f2a'}" opacity=".3"/>` + cloth('M356 92C370 30 420 6 500 0 486 30 490 62 510 94z', { k: 1, w: 7, on: tufts([[466, 18, 2.2, 18], [462, 32, 2.1, 18]], P.furHi, 3) })
    + cloth(body, { k: 2.6, w: 8, fuzz: .34, on: `<path d="M110 330C160 300 300 306 440 306S720 300 770 330C830 420 830 900 800 1010 770 1140 610 1196 440 1196S110 1140 80 1010C50 900 50 420 110 330z" fill="url(#belly)"/>${seam('M126 346C180 322 300 322 440 322S700 322 754 346', P.bellyDeep, 3, .9)}<path d="M250 120C300 98 360 90 420 92" stroke="${P.furHi}" stroke-width="13" stroke-linecap="round" fill="none"/>${blush(190, 268, 66, 58)}${blush(690, 268, 66, 58)}` })
    + ink('M216 222l58-32M664 222l-58-32', 17)
    + `<clipPath id="gum"><path d="${mouth}"/></clipPath><path d="${mouth}" fill="url(#mouth)"/><g clip-path="url(#gum)"><path d="M150 1160C150 1070 300 1034 440 1052C580 1034 730 1070 730 1160z" fill="${P.tongue}" opacity=".2"/><path d="${mouth}" fill="none" stroke="#2a0a1c" stroke-width="26" opacity=".35" filter="url(#b12)"/></g>${teeth}<path d="${mouth}" fill="none" stroke="${P.line}" stroke-width="8" stroke-linejoin="round"/>`;
}];
// ---- the dashboard: a long cloud, for the days that come
art.clouds = [900, 390, 1, () => cloth('M110 366C10 366-10 262 66 226C48 150 130 104 206 134C250 44 400 24 470 96C540 40 680 50 716 130C800 112 870 170 848 240C910 270 900 366 800 366C560 376 330 376 110 366z', { fill: 'cloud', deep: P === LOOKS.day ? '#9fb1d0' : '#33265a', k: 1.7, w: 6, fuzz: .3, on: ink('M66 226C86 220 104 224 116 232M848 240C834 236 820 240 812 248', 4, 'opacity=".35"') })];
// ---- the lock screen: it sleeps in front of the time, and what is typed is sewn into its smile
art.asleep = [2560, 960, 1, night => {
  const body = 'M-80 1100C-80 560 420 250 1000 214C1090 208 1470 208 1560 214C2140 250 2640 560 2640 1100z';
  return cloth('M1060 250C1080 110 1210 20 1420 6C1370 80 1380 160 1440 250z', { k: 2.4, w: 10, on: tufts([[1350, 34, 2.2, 40], [1344, 64, 2.1, 40], [1338, 96, 2.1, 36]], P.furHi, 6) + `<path d="M1130 190C1160 124 1210 84 1280 64" stroke="${P.furHi}" stroke-width="20" fill="none" stroke-linecap="round" opacity=".7"/>` })
    + cloth(body, { k: 4, w: 11, fuzz: .32, on: `<path d="M-80 1100C120 800 640 640 1280 640S2440 800 2640 1100z" fill="url(#belly)"/>${seam('M-60 1100C150 826 650 668 1280 668S2410 826 2620 1100', P.bellyDeep, 6, .8)}<path d="M420 420C600 320 800 276 1010 262" stroke="${P.furHi}" stroke-width="26" fill="none" stroke-linecap="round" opacity=".6"/>${ink('M250 640q70 60 60 150M340 590q76 60 66 150M2310 640q-70 60-60 150M2220 590q-76 60-66 150', 11, 'opacity=".4"')}` })
    + blush(720, 640, 150, 118) + blush(1840, 640, 150, 118) + ink('M700 490q86 74 190 6M1670 496q104 68 190-6', 22);
}];

// ---- the browser
const [browser, ...only] = process.argv.slice(2);
if (!browser) { console.error('node draw.mjs <browser> [name ...]'); process.exit(2); }
const profile = fs.mkdtempSync(path.join(os.tmpdir(), 'plush-'));
const run = spawn(browser, ['--headless=new', '--remote-debugging-port=0', `--user-data-dir=${profile}`, '--password-store=basic', '--no-first-run', '--hide-scrollbars', 'about:blank'], { stdio: 'ignore', detached: true });
const wait = ms => new Promise(r => setTimeout(r, ms));
let port;
for (let i = 0; i < 100 && !port; i++) { await wait(150); try { port = fs.readFileSync(path.join(profile, 'DevToolsActivePort'), 'utf8').split('\n')[0]; } catch {} }
const tab = await (await fetch(`http://127.0.0.1:${port}/json/new?about:blank`, { method: 'PUT' })).json();
const ws = new WebSocket(tab.webSocketDebuggerUrl);
await new Promise(ok => { ws.onopen = ok; });
let id = 0; const waiting = new Map();
ws.onmessage = m => { const d = JSON.parse(m.data); waiting.get(d.id)?.(d.result ?? d.error); waiting.delete(d.id); };
const send = (method, params = {}) => new Promise(ok => { waiting.set(++id, ok); ws.send(JSON.stringify({ id, method, params })); });
await send('Emulation.setDefaultBackgroundColorOverride', { color: { r: 0, g: 0, b: 0, a: 0 } });
const frame = (await send('Page.getFrameTree')).frameTree.frame.id;
for (const [name, [w, h, scale, draw]] of Object.entries(art)) {
  if (only.length && !only.includes(name)) continue;
  for (const look of ['day', 'night']) {
    P = LOOKS[look]; ids = 0;
    await send('Emulation.setDeviceMetricsOverride', { width: w, height: h, deviceScaleFactor: scale, mobile: false });
    await send('Page.setDocumentContent', { frameId: frame, html: `<body style="margin:0"><svg xmlns="http://www.w3.org/2000/svg" style="display:block" width="${w}" height="${h}" viewBox="0 0 ${w} ${h}">${defs()}${draw()}</svg>` });
    await wait(60);
    const shot = await send('Page.captureScreenshot', { format: 'png' });
    fs.writeFileSync(path.join(out, `${name}${look === 'night' ? '-night' : ''}.png`), Buffer.from(shot.data, 'base64'));
  }
}
try { process.kill(-run.pid); } catch {}
await wait(300);
fs.rmSync(profile, { recursive: true, force: true, maxRetries: 5, retryDelay: 200 });
process.exit(0);
