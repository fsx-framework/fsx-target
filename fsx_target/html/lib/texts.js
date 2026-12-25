// SPDX-License-Identifier: Apache-2.0
// The page's texts, from locales/<language>.json. The client script sends
// them once the page is ready.

let texts = {};

export function setTexts(all) {
  texts = all !== null && typeof all === 'object' ? all : {};
}

/** The text of `key`, with `{name}` taken from `vars`; the key when missing. */
export function T(key, vars = {}) {
  const text = typeof texts[key] === 'string' ? texts[key] : key;
  return text.replace(/\{(\w+)\}/g, (all, name) => (vars[name] === undefined ? all : String(vars[name])));
}
