// SPDX-License-Identifier: Apache-2.0
// The rows of the list and moving between them. Pure.

export const MAX_ROWS = 41;
export const WHEEL_ROWS = 10; // more do not fit around the eye

const text = (v, max) => (typeof v === 'string' ? v.slice(0, max) : '');

/** The rows the client script sent, with every field there. */
export function rowsOf(raw) {
  if (!Array.isArray(raw)) return [];
  return raw.slice(0, MAX_ROWS).filter((r) => r !== null && typeof r === 'object').map((r, i) => Object.freeze({
    index: i + 1,
    label: text(r.label, 80),
    description: text(r.description, 160),
    icon: text(r.icon, 256),
    colour: text(r.colour, 48),
    hold: typeof r.hold === 'number' && r.hold > 0 ? r.hold : 0,
    menu: r.menu === true,
    back: r.back === true,
    reason: text(r.reason, 160),
  }));
}

export const canChoose = (row) => Boolean(row) && row.reason === '';

/** The next row from `index` in direction `by` that can be chosen, or 0. */
export function nextRow(rows, index, by) {
  const n = rows.length;
  const from = index >= 1 && index <= n ? index - 1 : by > 0 ? -1 : n;
  for (let step = 1; step <= n; step += 1) {
    const i = (((from + by * step) % n) + n) % n;
    if (canChoose(rows[i])) return i + 1;
  }
  return 0;
}

/** Where the row marked in `old` is in `rows`: the list changed under it. */
export function follow(old, index, rows) {
  const was = old[index - 1];
  if (!was) return 0;
  const same = (r) => r !== undefined && r.label === was.label && r.back === was.back;
  return same(rows[index - 1]) ? index : (rows.find(same)?.index ?? 0);
}

/**
 * What a key does with the cursor in the list: `{ move }`, `{ choose }`
 * (0 for the marked row), 'back', 'close' or null.
 */
export function keyAction(key, rows) {
  if (key === 'Escape') return 'close';
  if (key === 'Backspace' || key === 'ArrowLeft') return 'back';
  if (key === 'ArrowDown' || key === 'Tab') return { move: 1 };
  if (key === 'ArrowUp') return { move: -1 };
  if (key === 'Enter' || key === ' ' || key === 'ArrowRight') return { choose: 0 };
  if (/^[1-9]$/.test(key) && Number(key) <= rows.length) return { choose: Number(key) };
  return null;
}

/** The places of `n` round buttons around the eye: angles in radians from
 * the top, clockwise, and the radius in rem. */
export function wheel(n, button = 3.5) {
  const radius = Math.max(7, (n * (button + 0.75)) / (2 * Math.PI));
  return { radius, spots: Array.from({ length: n }, (_, i) => {
    const angle = (i / n) * 2 * Math.PI;
    return { angle, x: Math.sin(angle) * radius, y: -Math.cos(angle) * radius };
  }) };
}

/** The row of a wheel of `n` that the pointer at (dx, dy) from the middle
 * points to, or 0 while it is on the eye. */
export function wheelRow(n, dx, dy, dead) {
  if (n === 0 || Math.hypot(dx, dy) < dead) return 0;
  const turn = (Math.atan2(dx, -dy) + 2 * Math.PI) % (2 * Math.PI);
  return (Math.round((turn / (2 * Math.PI)) * n) % n) + 1;
}
