// SPDX-License-Identifier: Apache-2.0
// The settings of the page, each checked and with a default. Pure.

import { styleName } from './styles.js';

const bool = (v, fallback) => (typeof v === 'boolean' ? v : fallback);
const num = (v, fallback, min, max) => (typeof v === 'number' && v >= min && v <= max ? v : fallback);
const one = (v, ...all) => (all.includes(v) ? v : all[0]);
const colour = (v) => (/^#[0-9a-f]{6}$/i.test(v ?? '') ? v : '');

/** The address when a picture may come from it, else "". */
export const pictureOf = (v) => (typeof v === 'string' && /^(https?|nui):\/\/[^\s"'()\\]+$/i.test(v) ? v : '');

export function settingsOf(raw) {
  const { eye = {}, list = {}, choose = {}, sound = {}, screen = {} } = raw !== null && typeof raw === 'object' ? raw : {};
  const style = styleName(eye.style, 'brackets');
  const image = pictureOf(eye.image);
  return Object.freeze({
    style,
    found: styleName(eye.found, style),
    image,
    imageFound: pictureOf(eye.imageFound) || image,
    size: num(eye.size, 22, 12, 120),
    thickness: num(eye.thickness, 1.2, 0.5, 4),
    filled: bool(eye.filled, false),
    colour: colour(eye.colour) || '#f5f5f6',
    colourFound: colour(eye.colourFound ?? '#f5f5f6'),
    opacity: num(eye.opacity, 80, 10, 100),
    grow: num(eye.grow, 104, 100, 200),
    animation: one(eye.animation, 'spin', 'none', 'pulse', 'blink', 'bounce'),
    shadow: bool(eye.shadow, true),
    x: num(eye.x, 50, 5, 95),
    y: num(eye.y, 50, 5, 95),
    layout: one(list.layout, 'list', 'compact', 'icons', 'wheel'),
    side: one(list.side, 'right', 'left', 'above', 'below'),
    gap: num(list.gap, 28, 8, 200),
    listSize: num(list.size, 100, 70, 150),
    listOpacity: num(list.opacity, 90, 30, 100),
    rows: num(list.rows, 8, 3, 20),
    icons: bool(list.icons, true),
    numbers: bool(list.numbers, true),
    direct: choose.mode === 'direct',
    quick: bool(choose.quick, false),
    volume: bool(sound.enabled, true) ? num(sound.volume, 20, 0, 100) : 0,
    accent: colour(screen.accent),
    motion: bool(screen.motion, true),
  });
}
