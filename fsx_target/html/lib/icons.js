// SPDX-License-Identifier: Apache-2.0
// Icons of the options, drawn for FSX with the pen of fsx_lib's: a
// 24-unit grid, a 1.6-unit round stroke, and an optional tint fill in the
// icon's accent. Pure data and lookups, no DOM. Shapes are only path,
// rect and circle, so nothing here can carry markup.
//
// An option's `icon` names one of these, one of fsx_lib's, or a class such
// as 'fas fa-car', which finds the nearest one.

import { glyphFor } from 'fsx-lib/lib/glyphs.js';

const shape = (tag, paint, attrs) => Object.freeze({ tag, paint, attrs: Object.freeze(attrs) });
const icon = (name, accent, shapes) => Object.freeze({ name, accent, shapes: Object.freeze(shapes) });

const ICON_LIST = [
  icon('eye', '#f5f5f6', [
    shape('path', 'both', { d: 'M2.25 12s3.6-6.25 9.75-6.25S21.75 12 21.75 12s-3.6 6.25-9.75 6.25S2.25 12 2.25 12Z' }),
    shape('circle', 'stroke', { cx: '12', cy: '12', r: '3' }),
    shape('circle', 'solid', { cx: '12', cy: '12', r: '1.1' }),
  ]),
  icon('hand', '#cfa66d', [
    shape('path', 'stroke', { d: 'M8 14V6.5a1.5 1.5 0 0 1 3 0V11' }),
    shape('path', 'stroke', { d: 'M11 10.5V4.75a1.5 1.5 0 0 1 3 0v5.75' }),
    shape('path', 'stroke', { d: 'M14 10.5V6.25a1.5 1.5 0 0 1 3 0V12' }),
    shape('path', 'stroke', { d: 'M17 11.5a1.5 1.5 0 0 1 3 0V15c0 3.6-2.9 6.25-6.5 6.25H12c-2.3 0-3.9-1.1-5.1-2.8L4 14.25a1.55 1.55 0 0 1 2.55-1.75L8 14' }),
  ]),
  icon('card', '#86a9c9', [
    shape('rect', 'both', { x: '2.75', y: '5.5', width: '18.5', height: '13', rx: '2' }),
    shape('path', 'stroke', { d: 'M2.75 9.75h18.5' }),
    shape('path', 'stroke', { d: 'M6 14.75h4', opacity: '0.6' }),
  ]),
  icon('bag', '#ff4d6a', [
    shape('path', 'both', { d: 'M5.25 8.25h13.5l-1 12.25H6.25Z' }),
    shape('path', 'stroke', { d: 'M9 10.5V7a3 3 0 0 1 6 0v3.5' }),
  ]),
  icon('handcuffs', '#b3b3ba', [
    shape('circle', 'stroke', { cx: '7', cy: '14.5', r: '4.25' }),
    shape('circle', 'stroke', { cx: '17', cy: '14.5', r: '4.25' }),
    shape('path', 'stroke', { d: 'M9.5 9.5l1.5-2h2l1.5 2M10.75 12.5h2.5' }),
  ]),
  icon('trash', '#b3b3ba', [
    shape('path', 'stroke', { d: 'M4.5 6.75h15M9 6.75V4.5h6v2.25M6.5 6.75l.9 13h9.2l.9-13M10.25 10.5v5.5M13.75 10.5v5.5' }),
  ]),
  icon('food', '#cfa66d', [
    shape('path', 'stroke', { d: 'M7 3.5v6a2.25 2.25 0 0 0 4.5 0v-6M9.25 3.5v17M16.75 20.5v-7h-2.5c0-5 .75-8.5 2.5-10Z' }),
  ]),
  icon('medical', '#ff4d6a', [
    shape('rect', 'stroke', { x: '3.5', y: '6.75', width: '17', height: '13', rx: '2' }),
    shape('path', 'stroke', { d: 'M9 6.75V4.25h6v2.5M12 10v6.5M8.75 13.25h6.5' }),
  ]),
  icon('leaf', '#8fa996', [
    shape('path', 'stroke', { d: 'M5 19C4 10.5 9 4.75 19.5 4.5 20 14 14.75 19.5 7.5 17.5M5 19.5c1.5-4 4.5-7 8.5-9' }),
  ]),
  icon('fire', '#e2622b', [
    shape('path', 'stroke', { d: 'M12 3c.5 3.5 5.75 5.75 5.75 11a5.75 5.75 0 0 1-11.5 0c0-2 .9-3.4 2-4.5.25 1.4.9 2.2 1.75 2.5C9.75 8.5 10.5 5.25 12 3Z' }),
  ]),
  icon('sword', '#b3b3ba', [
    shape('path', 'stroke', { d: 'M19.75 4.25L9.25 14.75M19.75 4.25h-4L6.75 13l4.25 4.25 8.75-9ZM5.5 13.25l5.25 5.25M7.75 16.25l-3.5 3.5' }),
  ]),
  icon('dice', '#dcdce0', [
    shape('rect', 'stroke', { x: '4', y: '4', width: '16', height: '16', rx: '3' }),
    shape('circle', 'solid', { cx: '8.75', cy: '8.75', r: '1.25' }),
    shape('circle', 'solid', { cx: '12', cy: '12', r: '1.25' }),
    shape('circle', 'solid', { cx: '15.25', cy: '15.25', r: '1.25' }),
  ]),
  icon('bed', '#9fb3c8', [
    shape('path', 'stroke', { d: 'M3 19V6M3 15.5h18M21 19v-5.5a3 3 0 0 0-3-3h-7.5v5M6.75 12.75h.01' }),
    shape('circle', 'stroke', { cx: '6.75', cy: '12', r: '1.6' }),
  ]),
  icon('bin', '#b3b3ba', [
    shape('path', 'stroke', { d: 'M5 8.5h14l-1.25 12H6.25ZM4 5.25h16v3.25H4Z' }),
  ]),
  icon('spray', '#86a9c9', [
    shape('path', 'stroke', { d: 'M8 21V11.5a3 3 0 0 1 3-3h2a3 3 0 0 1 3 3V21ZM10 8.5V5h4v3.5M17 4.75h.01M19.5 3.5h.01M19.5 6h.01' }),
  ]),
];

/** Every icon drawn here by name. A Map, so names such as `constructor` find nothing. */
export const TARGET_ICONS = new Map(ICON_LIST.map((i) => [i.name, i]));

/** Our name -> other names for much the same thing. */
const OTHERS = {
  hand: 'hand-holding hand-paper handshake hand-pointer hands hand-back-fist hand-fist hand-holding-hand hands-holding hand-holding-dollar',
  handcuffs: 'cuffs',
  door: 'door-open door-closed dungeon right-to-bracket right-from-bracket sign-in-alt sign-out-alt',
  car: 'car-side car-rear truck taxi motorcycle bicycle van-shuttle truck-pickup caravan truck-ramp-box warehouse car-burst',
  fuel: 'gas-pump charging-station oil-can',
  house: 'home building hotel city house-user',
  user: 'person user-tie user-large user-plus user-minus person-walking user-secret user-ninja user-doctor child',
  users: 'user-group people-group people-carry-box people-pulling',
  'id-card': 'address-card id-badge id-card-clip passport',
  box: 'box-open boxes-stacked boxes dolly cube cubes box-archive archive pallet suitcase-rolling',
  trash: 'trash-can trash-alt recycle',
  wrench: 'screwdriver-wrench screwdriver tools toolbox hammer cogs',
  gear: 'cog gears sliders',
  key: 'unlock-keyhole',
  card: 'credit-card money-check receipt',
  money: 'money-bill money-bill-wave money-bills dollar-sign sack-dollar coins piggy-bank hand-holding-usd',
  bank: 'building-columns landmark university',
  briefcase: 'wallet suitcase',
  chat: 'comment comments message comment-dots envelope bullhorn',
  phone: 'mobile mobile-screen headset walkie-talkie',
  bag: 'bag-shopping shopping-bag basket-shopping shopping-basket store shop',
  cart: 'cart-shopping shopping-cart cart-flatbed',
  lock: 'unlock lock-open vault user-lock',
  search: 'magnifying-glass binoculars magnifying-glass-plus',
  eye: 'eye-low-vision glasses',
  clipboard: 'clipboard-list clipboard-check file file-lines book list list-check pen pen-to-square file-signature newspaper',
  food: 'utensils burger pizza-slice hotdog ice-cream bowl-food mug-hot',
  water: 'bottle-water glass-water',
  bread: 'bread-slice cookie',
  medical: 'kit-medical briefcase-medical suitcase-medical syringe pills hospital stethoscope notes-medical',
  bandage: 'band-aid',
  heart: 'heart-pulse heartbeat',
  leaf: 'cannabis seedling tree plant-wilt',
  fire: 'fire-flame-curved fire-burner fire-extinguisher',
  sword: 'gun person-rifle khanda crosshairs',
  dice: 'dice-d6 dice-five gamepad',
  bed: 'couch chair bed-pulse',
  bin: 'dumpster dumpster-fire',
  spray: 'spray-can spray-can-sparkles soap broom shower',
  shirt: 'tshirt vest socks',
  star: 'certificate award',
  shield: 'shield-halved user-shield shield-alt',
  bell: 'concierge-bell bell-concierge',
  info: 'circle-info info-circle question circle-question',
  check: 'circle-check check-circle',
  close: 'xmark times ban circle-xmark',
  pin: 'location-dot map-pin location-pin',
  map: 'map-location map-location-dot',
  trunk: 'truck-loading',
  hood: 'car-battery',
  bolt: 'plug lightning',
  clock: 'stopwatch hourglass',
  plus: 'circle-plus',
  minus: 'circle-minus',
  back: 'arrow-left rotate-left',
};
const ALIASES = new Map(Object.entries(OTHERS).flatMap(([ours, names]) => names.split(' ').map((name) => [name, ours])));
const FAMILY = new Set(['fas', 'far', 'fab', 'fal', 'fad', 'fa', 'solid', 'regular', 'light', 'duotone', 'brands', 'fw']);

const named = (name) => TARGET_ICONS.get(name) ?? glyphFor(name);

/**
 * The drawing for an option's `icon`: a name, or a class list such as
 * 'fas fa-car'. Null when there is none; the page then draws a dot.
 * @param {unknown} name
 */
export function iconOf(name) {
  if (typeof name !== 'string') return null;
  for (const word of [name, ...name.trim().split(/\s+/)]) {
    const bare = word.startsWith('fa-') ? word.slice(3) : word;
    if (FAMILY.has(bare)) continue;
    const found = named(bare) ?? named(ALIASES.get(bare));
    if (found) return found;
  }
  return null;
}
