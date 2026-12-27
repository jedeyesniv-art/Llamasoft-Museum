// Which names may be shown. Not clever, and not meant to be: the rest is the admin tool's (tools/scores_admin.py).
const LETTERS = /^[A-Za-z0-9 .!&_-]{1,16}$/;   // (what the launcher's text field can type)
const rot = (s) => s.replace(/[a-z]/g, (c) => String.fromCharCode((c.charCodeAt(0) - 84) % 26 + 97));
// (written in ROT13, so that this file is no list of them) ANYWHERE: refused inside another word too; ALONE: only by themselves.
const ANYWHERE = rot('shpx phag avttre avttn snttbg cnrqb enxurnq wvmm juber fyhg ergneq uvgyre jnaxre obyybpx nefrubyr nffubyr').split(' ');
const ALONE = new Set(rot('fuvg snt fcvp xvxr puvax pbba qlxr genaal anmv encr encvfg gjng phz cvff gvgf qvpx pbpx chffl nany nahf').split(' '));
const LEET = { 0: 'o', 1: 'i', 3: 'e', 4: 'a', 5: 's', 7: 't', 8: 'b', '!': 'i' };

export function goodName(name) {
  if (!LETTERS.test(name) || !/[A-Za-z0-9]/.test(name) || name !== name.trim()) return false;
  const plain = name.toLowerCase().replace(/[0134578!]/g, (c) => LEET[c]);
  const joined = plain.replace(/[^a-z]/g, '').replace('scunthorpe', '');
  if (ANYWHERE.some((w) => joined.includes(w)) || ALONE.has(joined)) return false;
  return !plain.split(/[^a-z]+/).some((w) => ALONE.has(w));
}
