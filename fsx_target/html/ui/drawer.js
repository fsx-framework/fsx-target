// SPDX-License-Identifier: Apache-2.0
// The player's own settings, with the eye and a few rows to look at
// meanwhile. The client script says which settings there are and keeps the
// choices; each change comes back as new settings.

import { post } from 'fsx-lib/lib/nui.js';
import { drawStyle, STYLES } from '../lib/styles.js';
import { T } from '../lib/texts.js';
import { picks, slider, toggle } from './controls.js';
import { $, icon, part } from './parts.js';

const COLOURS = ['#cb0219', '#e2622b', '#d9a521', '#3fa35b', '#1f9e9a', '#2f7fe0', '#7b5be0', '#d2559b', '#f5f5f6'];
const DRAWN = new Set(['eye.style', 'eye.found']);
let owed = null; // the last change of a slider, sent once per moment

async function ask(change) {
  const reply = await post('setting', change);
  // refused: the server took the setting back meanwhile
  if (reply.view && (change.all || !reply.ok)) draw(reply.view);
}

function later(key, value) {
  if (owed) clearTimeout(owed.timer);
  if (owed && owed.key !== key) ask({ key: owed.key, value: owed.value });
  owed = { key, value, timer: setTimeout(() => {
    owed = null;
    ask({ key, value });
  }, 40) };
}

const drawing = (o) => (o.value !== 'none' && Object.hasOwn(STYLES, o.value) ? { ...o, drawing: drawStyle(o.value) } : o);

const ROWS = Object.freeze({
  number: (def) => slider({ ...def, unit: def.unit === '%' ? '%' : def.unit ? ` ${def.unit}` : '', change: (v) => later(def.key, v) }),
  boolean: (def) => toggle({ ...def, change: (v) => ask({ key: def.key, value: v }) }),
  select: (def) => picks({ ...def, options: (def.options ?? []).map(DRAWN.has(def.key) ? drawing : (o) => o), change: (v) => ask({ key: def.key, value: v }) }),
  colour: (def) => picks({
    ...def, change: (v) => ask({ key: def.key, value: v }),
    options: [...(def.auto ? [{ value: '', label: T('drawer.server') }] : []), ...COLOURS.map((c) => ({ value: c, colour: c }))],
  }),
});

function draw(view) {
  const groups = Array.isArray(view?.groups) ? view.groups : [];
  $('drawer-body').replaceChildren(...groups.flatMap((g) => {
    const rows = g.settings.filter((s) => ROWS[s.type]).map((s) => ROWS[s.type](s));
    return rows.length ? [part('h3', '', g.label), ...rows] : [];
  }));
}

export async function openDrawer(motion) {
  $('drawer').hidden = false;
  if (motion) $('drawer').animate([{ transform: 'translateX(100%)' }, { transform: 'none' }], { duration: 220, easing: 'cubic-bezier(0.22, 1, 0.36, 1)' });
  const reply = await post('setting', {});
  if (reply.ok) draw(reply.view);
}

export function closeDrawer() {
  $('drawer').hidden = true;
}

/** What shows beside the settings. */
export const sampleRows = () => [
  { label: T('sample.open'), icon: 'door' },
  { label: T('sample.talk'), icon: 'chat', description: T('sample.more') },
  { label: T('sample.search'), icon: 'search', menu: true },
  { label: T('sample.locked'), icon: 'key', reason: T('locked.items') },
];

export function initDrawer() {
  $('drawer-close').append(icon('close'));
  $('drawer-close').addEventListener('click', () => post('drawerClose'));
  $('drawer-reset').addEventListener('click', () => ask({ all: true }));
}
