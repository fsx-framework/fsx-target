// SPDX-License-Identifier: Apache-2.0
// The options beside the eye, in one of four layouts. It draws the rows and
// reports `mark(index)`, `press(index)` and `release()` of the pointer.

import { canChoose, wheel, WHEEL_ROWS } from '../lib/rows.js';
import { $, icon, part } from './parts.js';

const KEYS = 9;
let nodes = [];
let bar = null; // the running animation of a held row

/** The layout for this many rows: a full circle becomes a list. */
export const layoutFor = (s, count) => (s.layout === 'wheel' && count > WHEEL_ROWS ? 'list' : s.layout);

function rowNode(row, s, keys) {
  const node = part('div', 'row');
  node.setAttribute('role', 'option');
  node.dataset.index = String(row.index);
  node.classList.toggle('off', !canChoose(row));
  node.classList.toggle('back', row.back);
  node.append(part('i', 'fill'));
  if (s.icons || s.layout === 'icons' || s.layout === 'wheel') {
    const box = part('span', 'chip');
    if (row.colour) box.style.color = row.colour;
    box.append(icon(row.icon));
    node.append(box);
  }
  const words = part('span', 'words');
  words.append(part('b', '', row.label));
  const more = row.reason || row.description;
  if (more) words.append(part('small', '', more));
  node.append(words);
  if (!canChoose(row)) node.append(icon('lock'));
  else if (row.menu) node.append(icon('chevron-right'));
  if (keys && s.numbers && row.index <= KEYS) node.append(part('kbd', '', String(row.index)));
  return node;
}

function placeWheel(box, rows) {
  const { radius, spots } = wheel(rows.length);
  box.style.setProperty('--radius', `${radius}rem`);
  nodes.forEach((node, i) => {
    node.style.left = `${spots[i].x}rem`;
    node.style.top = `${spots[i].y}rem`;
  });
}

/** Draw the rows. `keys` shows the number keys, `fresh` lets them appear. */
export function drawList(rows, s, { keys, fresh }) {
  const box = $('list');
  fillRow(0, 0);
  box.hidden = rows.length === 0;
  const layout = layoutFor(s, rows.length);
  box.className = `list ${layout === 'list' ? 'rows' : layout} ${s.side}${fresh && s.motion ? ' fresh' : ''}`;
  nodes = rows.map((row) => rowNode(row, { ...s, layout }, keys));
  const name = part('p', 'name');
  name.setAttribute('aria-hidden', 'true');
  box.replaceChildren(...nodes, ...(layout === 'icons' || layout === 'wheel' ? [name] : []));
  if (layout === 'wheel') placeWheel(box, rows);
}

/** Take the settings of the list. */
export function styleList(s) {
  const box = $('list');
  box.style.setProperty('--gap', `${s.gap / 16}rem`);
  box.style.setProperty('--list-size', String(s.listSize / 100));
  box.style.setProperty('--dark', String(s.listOpacity / 100));
  box.style.setProperty('--rows', String(s.rows));
}

/** Show row `index` as the marked one, 0 for none. */
export function markRow(rows, index) {
  nodes.forEach((node, i) => {
    const on = i + 1 === index;
    node.setAttribute('aria-selected', String(on));
    if (on && node.parentElement.scrollHeight > node.parentElement.clientHeight) node.scrollIntoView({ block: 'nearest' });
  });
  const name = $('list').querySelector('.name');
  const row = rows[index - 1];
  if (name) name.textContent = row ? row.reason || row.label : '';
}

/** Fill row `index` over `ms`, of which `past` are over; calls `done` at the
 * end. 0 stops it. */
export function fillRow(index, ms, done = () => {}, past = 0) {
  if (bar) bar.cancel();
  bar = null;
  const node = nodes[index - 1]?.querySelector('.fill');
  if (!node) return;
  bar = node.animate([{ transform: 'scaleX(0)', opacity: 1 }, { transform: 'scaleX(1)', opacity: 1 }], { duration: ms, easing: 'linear', fill: 'forwards' });
  bar.currentTime = Math.min(past, ms);
  bar.onfinish = done;
}

const indexOf = (event) => Number(event.target.closest?.('.row')?.dataset.index ?? 0);

export function initList({ mark, press, release }) {
  const box = $('list');
  box.addEventListener('pointermove', (event) => { const i = indexOf(event); if (i) mark(i); });
  box.addEventListener('pointerdown', (event) => { const i = indexOf(event); if (i && event.button === 0) press(i); });
  window.addEventListener('pointerup', release);
}
