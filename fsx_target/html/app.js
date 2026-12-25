// SPDX-License-Identifier: Apache-2.0
// The page: shows the eye and its options as the client script says, and
// with the cursor in the list tells it what the player chose. The messages
// are listed in client/eye.lua. While the eye is closed nothing runs here.

import { pageAccent } from 'fsx-lib/theme.js';
import { listen, post } from 'fsx-lib/lib/nui.js';
import { canChoose, follow, keyAction, nextRow, rowsOf, wheelRow } from './lib/rows.js';
import { settingsOf } from './lib/settings.js';
import { play } from './lib/sound.js';
import { setTexts, T } from './lib/texts.js';
import { closeDrawer, initDrawer, openDrawer, sampleRows } from './ui/drawer.js';
import { drawEye, styleEye } from './ui/eye.js';
import { drawList, fillRow, initList, layoutFor, markRow, styleList } from './ui/list.js';
import { $ } from './ui/parts.js';

const S = {
  settings: settingsOf(null),
  open: false, preview: false, cursor: false,
  rows: [], token: 0, index: 0,
  first: 1,    // the row marked first
  release: '', // the key that closes the eye when it comes up, if it does
  held: null,  // the row being held: { index, ms, since, done? }; done with the cursor
  busy: false,
};

const sound = (name) => play(name, S.settings.volume, window);

function mark(index) {
  S.index = index;
  markRow(S.rows, index);
}

function hold(held) {
  S.held = held;
  fillRow(held?.index ?? 0, held?.ms ?? 0, held?.done, held ? performance.now() - held.since : 0);
}

function draw(fresh = false) {
  const s = S.settings;
  drawEye(s, S.rows.length > 0);
  drawList(S.rows, s, { keys: S.cursor || s.quick || S.preview, fresh });
  mark(S.index);
  if (S.held) hold(S.held);
}

/** The held row in the rows that came, or null when it cannot go on. */
function keptHold(before, next) {
  const index = S.held ? follow(before, S.held.index, next) : 0;
  return canChoose(next[index - 1]) && next[index - 1].hold === S.held.ms ? { ...S.held, index } : null;
}

function takeRows({ rows, token, focus }) {
  const next = rowsOf(rows);
  const before = S.rows;
  const kept = S.cursor ? follow(before, S.index, next) : 0;
  const marked = S.cursor || S.settings.direct ? focus : 0;
  Object.assign(S, { rows: next, token, first: focus, index: kept || marked, held: keptHold(before, next) });
  const other = next[0]?.label !== before[0]?.label;
  draw(other);
  if (before.length === 0 && next.length > 0 && !S.preview) sound('found');
}

async function choose(index) {
  const row = S.rows[index - 1];
  if (!row || S.busy) return;
  if (!canChoose(row)) return void sound('refuse');
  S.busy = true;
  const reply = await post('select', { token: S.token, index });
  S.busy = false;
  if (!reply.ok && reply.code !== 'STALE') sound('refuse');
}

/** The mouse button or a key went down on a row. */
function press(index) {
  if (!S.cursor || S.held) return;
  const row = S.rows[index - 1];
  if (!canChoose(row) || !row.hold) return void choose(index);
  hold({ index, ms: row.hold, since: performance.now(), done: () => {
    const at = S.held?.index ?? 0;
    S.held = null;
    choose(at);
  } });
}

function release() {
  if (S.held?.done) hold(null);
}

function setCursor(on) {
  S.cursor = on;
  if (on && !S.index) S.index = S.first;
  if (!on) {
    release();
    if (!S.settings.direct) S.index = 0;
  }
  if (S.open) draw();
}

function setOpen(on) {
  if (S.open !== on) sound(on ? 'open' : 'close');
  Object.assign(S, { open: on, cursor: false, rows: [], index: 0, held: null, busy: false });
  $('spot').hidden = !on;
  draw();
}

function setPreview(on) {
  S.preview = on;
  $('spot').hidden = !on;
  if (on) {
    takeRows({ rows: sampleRows(), token: 0, focus: 1 });
    mark(1);
    openDrawer(S.settings.motion);
  } else {
    S.rows = [];
    closeDrawer();
  }
}

function takeSettings(raw) {
  const s = settingsOf(raw);
  S.settings = s;
  pageAccent(s.accent);
  styleEye(s);
  styleList(s);
  draw();
}

function takeTexts({ texts }) {
  setTexts(texts);
  for (const node of document.querySelectorAll('[data-text]')) node.textContent = T(node.dataset.text);
  $('drawer-close').setAttribute('aria-label', T('drawer.close'));
  $('list').setAttribute('aria-label', T('list.label'));
}

const HEAR = {
  texts: takeTexts,
  settings: takeSettings,
  eye: (m) => setOpen(m.on === true),
  options: (m) => { if (S.open) takeRows(m); },
  cursor: (m) => {
    S.release = typeof m.release === 'string' ? m.release : '';
    setCursor(m.on === true);
  },
  focus: (m) => mark(m.index),
  fill: (m) => hold(m.index ? { index: m.index, ms: m.ms, since: performance.now() } : null),
  picked: () => sound('pick'),
  drawer: (m) => setPreview(m.on === true),
  debug: (m) => {
    const lines = Array.isArray(m.lines) ? m.lines : [];
    $('debug').hidden = lines.length === 0;
    $('debug').textContent = lines.join('\n');
  },
};

listen((m) => {
  if (Object.hasOwn(HEAR, m.type)) HEAR[m.type](m);
});

initList({ mark: (i) => { if ((S.cursor || S.preview) && !S.held && i !== S.index) mark(i); }, press, release });
initDrawer();

window.addEventListener('pointermove', (event) => {
  if (!S.cursor || S.held || layoutFor(S.settings, S.rows.length) !== 'wheel') return;
  const { size, x, y } = S.settings;
  const i = wheelRow(S.rows.length, event.clientX - (window.innerWidth * x) / 100, event.clientY - (window.innerHeight * y) / 100, size);
  if (i && i !== S.index) mark(i);
});

window.addEventListener('keydown', (event) => {
  if (S.preview && event.key === 'Escape') post('drawerClose');
  if (!S.cursor) return;
  const does = keyAction(event.key, S.rows);
  if (!does) return;
  event.preventDefault();
  if (event.repeat && !does.move) return;
  if (does === 'close' || does === 'back') post(does);
  else if (does.move) mark(nextRow(S.rows, S.index, does.move));
  else press(does.choose || S.index);
});

window.addEventListener('keyup', (event) => {
  release();
  // in case the game misses the key coming up while the page has the keyboard
  if (S.cursor && S.release && event.key.toLowerCase() === S.release) post('close');
});

window.addEventListener('contextmenu', (event) => {
  event.preventDefault();
  if (S.cursor) post(S.rows[0]?.back ? 'back' : 'blur');
});

post('ready');
