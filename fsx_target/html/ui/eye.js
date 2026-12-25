// SPDX-License-Identifier: Apache-2.0
// The eye itself: a drawn shape or the owner's picture, one while there is
// nothing to choose and one over a target.

import { drawStyle } from '../lib/styles.js';
import { $, part } from './parts.js';

const ANIMATIONS = ['pulse', 'blink', 'spin', 'bounce'];
let drawn = '';

/** Take the settings of the eye. */
export function styleEye(s) {
  const spot = $('spot');
  const vars = {
    '--x': `${s.x}vw`, '--y': `${s.y}vh`, '--size': `${s.size / 16}rem`, '--thickness': String(s.thickness),
    '--colour': s.colour, '--found': s.colourFound || 'var(--fsx-color-accent)', '--idle': String(s.opacity / 100), '--grow': String(s.grow / 100),
  };
  for (const [name, value] of Object.entries(vars)) spot.style.setProperty(name, value);
  const eye = $('eye');
  for (const name of ANIMATIONS) eye.classList.toggle(name, s.motion && s.animation === name);
  eye.classList.toggle('shadow', s.shadow);
  spot.classList.toggle('still', !s.motion);
  drawn = '';
}

/** Draw the eye: `found` over a target with options. */
export function drawEye(s, found) {
  const eye = $('eye');
  eye.classList.toggle('found', found);
  const image = found ? s.imageFound : s.image;
  const style = found ? s.found : s.style;
  const want = `${image}|${style}|${s.filled}`;
  if (want === drawn) return;
  drawn = want;
  if (!image) return void eye.replaceChildren(drawStyle(style, s.filled));
  const img = part('img', 'shape');
  img.alt = '';
  // a picture that does not load gives way to the shape
  img.addEventListener('error', () => { if (drawn === want) eye.replaceChildren(drawStyle(style, s.filled)); });
  img.src = image;
  eye.replaceChildren(img);
}
