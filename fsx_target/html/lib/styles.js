// SPDX-License-Identifier: Apache-2.0
// The shapes of the eye, drawn for FSX on a 24-unit grid. Each part is an
// SVG tag and its attributes: `solid` parts are filled, `closed` ones only
// with the setting for it. Pure data, so nothing here can carry markup.

const part = (tag, attrs, kind = 'line') => Object.freeze({ tag, attrs: Object.freeze(attrs), kind });
const line = (d, kind) => part('path', { d }, kind);
const ring = (r, kind) => part('circle', { cx: '12', cy: '12', r: String(r) }, kind);

const LID = 'M2.25 12s3.6-6.25 9.75-6.25S21.75 12 21.75 12s-3.6 6.25-9.75 6.25S2.25 12 2.25 12Z';
const CORNERS = 'M7.5 3.5h-4v4M16.5 3.5h4v4M7.5 20.5h-4v-4M16.5 20.5h4v-4';

export const STYLES = Object.freeze({
  eye: [line(LID), ring(3), ring(1.1, 'solid')],
  almond: [line('M1.5 13.5C4.5 8 8.6 5.25 13 5.25c4 0 7.2 2 9.5 5.25-2.6 5.2-6.4 8.25-11 8.25-4.1 0-7.4-1.8-10-5.25Z'), ring(4), ring(1.75, 'solid')],
  iris: [ring(8.5), ring(3.4, 'solid'), line('M12 5.6v2M12 16.4v2M5.6 12h2M16.4 12h2M7.5 7.5l1.4 1.4M15.1 15.1l1.4 1.4M7.5 16.5l1.4-1.4M15.1 8.9l1.4-1.4')],
  cat: [line(LID), line('M12 7.4c1.35 1.4 2 2.95 2 4.6s-.65 3.2-2 4.6c-1.35-1.4-2-2.95-2-4.6s.65-3.2 2-4.6Z', 'solid')],
  lashes: [line('M3 13.5s3.4-5 9-5 9 5 9 5-3.4 5-9 5-9-5-9-5Z'), ring(1.5, 'solid'), line('M12 5.75V3.5M7.4 6.9L6.3 4.9M16.6 6.9l1.1-2M4 9.4L2.4 7.8M20 9.4l1.6-1.6')],
  robot: [part('rect', { x: '2.5', y: '6.5', width: '19', height: '11', rx: '3.5' }), ring(2.9), ring(1, 'solid'), line('M5.6 12h1.6M16.8 12h1.6')],
  scan: [line(CORNERS), line('M5.5 12s2.4-4 6.5-4 6.5 4 6.5 4-2.4 4-6.5 4-6.5-4-6.5-4Z'), ring(1.4, 'solid')],
  dot: [ring(3, 'solid')],
  ring: [ring(8, 'closed')],
  target: [ring(8), ring(2, 'solid')],
  crosshair: [ring(6.5), line('M12 2v5M12 17v5M2 12h5M17 12h5')],
  plus: [line('M12 4v16M4 12h16')],
  brackets: [line(CORNERS)],
  hexagon: [line('M12 3l7.8 4.5v9L12 21l-7.8-4.5v-9Z', 'closed')],
  diamond: [line('M12 3.5L20.5 12 12 20.5 3.5 12Z', 'closed')],
  triangle: [line('M12 4.5l8.5 15h-17Z', 'closed')],
  hand: [line('M8 14V6.5a1.5 1.5 0 0 1 3 0V11'), line('M11 10.5V4.75a1.5 1.5 0 0 1 3 0v5.75'), line('M14 10.5V6.25a1.5 1.5 0 0 1 3 0V12'),
    line('M17 11.5a1.5 1.5 0 0 1 3 0V15c0 3.6-2.9 6.25-6.5 6.25H12c-2.3 0-3.9-1.1-5.1-2.8L4 14.25a1.55 1.55 0 0 1 2.55-1.75L8 14')],
  none: [],
});

/** The name when there is such a style, else `fallback`. */
export const styleName = (name, fallback = 'eye') => (typeof name === 'string' && Object.hasOwn(STYLES, name) ? name : fallback);

const SVG = 'http://www.w3.org/2000/svg';

/** An <svg> of a style. `filled` fills its closed parts. */
export function drawStyle(name, filled = false, doc = document) {
  const svg = doc.createElementNS(SVG, 'svg');
  svg.setAttribute('viewBox', '0 0 24 24');
  svg.setAttribute('aria-hidden', 'true');
  svg.setAttribute('class', 'shape');
  for (const { tag, attrs, kind } of STYLES[styleName(name)]) {
    const node = doc.createElementNS(SVG, tag);
    for (const [key, value] of Object.entries(attrs)) node.setAttribute(key, value);
    if (kind === 'solid' || (kind === 'closed' && filled)) node.setAttribute('class', 'solid');
    svg.append(node);
  }
  return svg;
}
