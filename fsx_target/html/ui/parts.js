// SPDX-License-Identifier: Apache-2.0
// Elements and drawings the page is made of.

import { iconOf } from '../lib/icons.js';
import { pictureOf } from '../lib/settings.js';

export const $ = (id) => document.getElementById(id);

export function part(tag, className, text) {
  const node = document.createElement(tag);
  if (className) node.className = className;
  if (text !== undefined) node.textContent = text;
  return node;
}

const SVG = 'http://www.w3.org/2000/svg';

/** A drawn icon, a picture from an address, or a dot. */
export function icon(name) {
  const address = pictureOf(name);
  if (address) {
    const img = part('img', 'icon');
    img.src = address;
    img.alt = '';
    return img;
  }
  const data = iconOf(name);
  if (!data) return part('i', 'icon icon-dot');
  const svg = document.createElementNS(SVG, 'svg');
  svg.setAttribute('viewBox', '0 0 24 24');
  svg.setAttribute('aria-hidden', 'true');
  svg.setAttribute('class', 'icon');
  for (const { tag, attrs, paint } of data.shapes) {
    const node = document.createElementNS(SVG, tag);
    for (const [key, value] of Object.entries(attrs)) node.setAttribute(key, value);
    node.setAttribute('class', paint);
    svg.append(node);
  }
  return svg;
}
