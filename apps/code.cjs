// Loaded into Code - OSS by code.sh, before its own start: puts the theme's code.css over its windows, and again when the theme changes.
const { app } = require('electron'), fs = require('fs'), path = require('path');
const sheet = path.join(process.env.XDG_DATA_HOME || path.join(process.env.HOME, '.local/share'), 'aryshell/code.css');
const windows = new Map();   // each with the key of the style in it
const read = () => { try { return fs.readFileSync(sheet, 'utf8'); } catch { return ''; } };   // no file: the programs do not follow
async function paint(page) {
  const old = windows.get(page), css = read();
  windows.set(page, css ? await page.insertCSS(css) : '');
  if (old) await page.removeInsertedCSS(old);
}
app.on('web-contents-created', (_, page) => {
  page.on('dom-ready', () => {
    if (!/^vscode-file:.*\/workbench[^/]*\.html/.test(page.getURL())) return;   // not into pages that an extension shows
    windows.delete(page); paint(page).catch(() => {});
  });
  page.once('destroyed', () => windows.delete(page));
});
// Code's own "Restart" starts code.mjs and leaves out what came before it, this file too: it goes by our start script instead.
const restart = app.relaunch.bind(app), start = path.join(path.dirname(sheet), 'code.sh');
app.relaunch = options => restart(fs.existsSync(start) ? { ...options, execPath: start } : options);
// Code keeps a look that it has read once and watches only the file of the one in use: dark, another theme, then light gave
// the light colours of the theme before. So both files are put down again as they are, when Code has had time to change over.
const looks = path.join(process.env.HOME, '.vscode-oss/extensions/aryshell.theme-1.0.0/themes');
let later;
function again() {
  for (const name of ['dark.json', 'light.json']) try {
    const file = path.join(looks, name), fresh = path.join(looks, `.${name}.${process.pid}`);
    fs.writeFileSync(fresh, fs.readFileSync(file)); fs.renameSync(fresh, file);
  } catch {}   // no file: the programs do not follow
}
fs.watchFile(sheet, { interval: 700, persistent: false }, () => {
  for (const page of windows.keys()) paint(page).catch(() => {});
  clearTimeout(later); later = setTimeout(again, 1500);
});
