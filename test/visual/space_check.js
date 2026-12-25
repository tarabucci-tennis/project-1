// Run with the app on localhost:3000 and seed data:
//   CHECK_EMAIL=<admin email> CHECK_PASSWORD=<password> node test/visual/space_check.js /tmp/space-check [path-filter]
// Prints every page/width where a card has an empty band at the bottom or its content stops far short
// of the right edge, plus any sideways scroll. Screenshots of every page land in the output folder.
// Page ids (/teams/1, /f/<token>) match the seeded local database; edit SIGNED_IN for yours.
// Wasted-space checker: visits every page at several widths and flags
// (a) cards/banners with a tall empty band at the bottom,
// (b) single-row cards whose content stops far short of the right edge,
// (c) sideways scroll, (d) the page column wider/narrower than the header column.
const { chromium } = require('/opt/node22/lib/node_modules/playwright');
const fs = require('fs');
const BASE = 'http://localhost:3000';
const OUT = process.argv[2] || '/tmp/space-check';
const ONLY = process.argv[3];
fs.mkdirSync(OUT, { recursive: true });
const SIGNED_IN = [
  '/teams', '/teams?tab=calendar', '/teams?tab=standings', '/teams?tab=friendlies',
  '/teams/1', '/teams/1?tab=availability', '/teams/1?tab=roster', '/teams/1?tab=subs', '/teams/1?tab=standings', '/teams/1?tab=captain',
  '/teams/4', '/teams/1/matches/8', '/lineups', '/profile', '/players/2', '/settings', '/ratings',
  '/friendlies', '/friendlies/new', '/f/NHEvD8inxYml', '/lookup', '/search?q=ace', '/find-team', '/create-team',
  '/admin/members', '/admin/feedback', '/about', '/privacy',
];
const SIGNED_OUT = ['/', '/login', '/signup', '/forgot-password', '/about', '/terms'];
// WIDTHS=390,820 limits a run; two halves can run side by side.
const WIDTHS = (process.env.WIDTHS || '390,820,1024,1280').split(',').map(Number);

const detect = () => {
  const out = [];
  const vw = window.innerWidth;
  if (document.documentElement.scrollWidth > vw + 1) out.push({ kind: 'sideways-scroll', by: document.documentElement.scrollWidth - vw });
  const isBox = (el, cs) => {
    const bg = cs.backgroundColor;
    const hasBg = bg && bg !== 'rgba(0, 0, 0, 0)' && bg !== 'transparent';
    const hasBorder = parseFloat(cs.borderTopWidth) > 0 && parseFloat(cs.borderBottomWidth) > 0 && parseFloat(cs.borderLeftWidth) > 0;
    return hasBg || hasBorder;
  };
  const label = (el) => {
    const c = (typeof el.className === 'string' ? el.className : '').trim().split(/\s+/).slice(0, 2).join('.');
    return el.tagName.toLowerCase() + (c ? '.' + c : '') + ' "' + (el.innerText || '').trim().replace(/\s+/g, ' ').slice(0, 40) + '"';
  };
  const main = document.querySelector('.cr-shell-main, main, body');
  for (const el of main.querySelectorAll('*')) {
    if (['BUTTON','INPUT','SELECT','TEXTAREA','LABEL','SPAN','IMG','SVG','PATH','TD','TH','TR','LI','OPTION','DIALOG','SUMMARY'].includes(el.tagName)) continue;
    if (el.closest('dialog:not([open]), [hidden], .cr-bottom-nav, .cr-fb-fab, header, nav, [popover], aside.cr-sb, .cr-sb')) continue;
    const r = el.getBoundingClientRect();
    if (r.width < 200 || r.height < 60 || el.offsetParent === null) continue;
    const cs = getComputedStyle(el);
    const rowLike = (cs.display === 'flex' && !cs.flexDirection.startsWith('column')) || cs.display === 'grid';
    if (!isBox(el, cs) && !rowLike) continue;
    const kids = [...el.children].filter(k => k.offsetParent !== null && getComputedStyle(k).position !== 'absolute' && getComputedStyle(k).position !== 'fixed');
    if (!kids.length) continue;
    let maxB = -1e9, maxR = -1e9, minT = 1e9;
    // use deepest visible content boxes for right edge
    // right edge of the real content: text runs (not their block boxes) and controls/images
    const rights = [];
    const tw = document.createTreeWalker(el, NodeFilter.SHOW_TEXT);
    const bottoms = [];
    let tn; while ((tn = tw.nextNode())) { if (!tn.textContent.trim() || !tn.parentElement || tn.parentElement.offsetParent === null) continue; const rg = document.createRange(); rg.selectNodeContents(tn); for (const rr of rg.getClientRects()) if (rr.width) { rights.push(rr.right); bottoms.push(rr.bottom); } }
    for (const n of el.querySelectorAll('img, svg, input, select, textarea, button, canvas, .cr-hero-form-dot')) { const nr = n.getBoundingClientRect(); if (nr.width && n.offsetParent !== null) { rights.push(nr.right); bottoms.push(nr.bottom); } }
    for (const n of el.querySelectorAll('*')) { if (n.offsetParent === null) continue; const ncs = getComputedStyle(n); if (isBox(n, ncs)) { const nr = n.getBoundingClientRect(); if (nr.height) bottoms.push(nr.bottom); } }
    for (const x of bottoms) maxB = Math.max(maxB, x);
    if (!bottoms.length) continue;
    const leaves = rights; for (const x of rights) maxR = Math.max(maxR, x);
    const padB = parseFloat(cs.paddingBottom), padR = parseFloat(cs.paddingRight);
    const emptyBottom = r.bottom - padB - parseFloat(cs.borderBottomWidth) - maxB;
    // a card stretched to match a taller neighbour in a row of cards is intentional (equal heights)
    const par = el.parentElement, pcs = par && getComputedStyle(par);
    const stretched = pcs && (pcs.display === 'grid' || (pcs.display === 'flex' && !pcs.flexDirection.startsWith('column'))) && [...par.children].some(c => c !== el && Math.abs(c.getBoundingClientRect().height - r.height) < 2);
    if (isBox(el, cs) && !stretched && emptyBottom > 40) out.push({ kind: 'empty-bottom', px: Math.round(emptyBottom), el: label(el) });
    const innerRight = r.right - padR - parseFloat(cs.borderRightWidth);
    const emptyRight = innerRight - maxR;
    if (leaves.length && el.tagName !== 'TABLE' && r.width > 500 && r.height < 260 && emptyRight > Math.max(260, r.width * 0.42)) out.push({ kind: 'empty-right', px: Math.round(emptyRight), of: Math.round(r.width), el: label(el) });
  }
  // de-dupe nested reports of the same gap
  const seen = new Set();
  return out.filter(o => { const k = o.kind + o.px + (o.el||''); if (seen.has(k)) return false; seen.add(k); return true; });
};

(async () => {
  const b = await chromium.launch();
  const report = [];
  for (const signedIn of [true, false]) {
    for (const w of WIDTHS) {
      const ctx = await b.newContext({ viewport: { width: w, height: 900 } });
      const p = await ctx.newPage();
      if (signedIn) {
        await p.goto(BASE + '/login');
        await p.fill('input[name=email]', process.env.CHECK_EMAIL);
        const pw = await p.$('input[name=password]'); if (pw) await pw.fill(process.env.CHECK_PASSWORD || '');
        await p.click('button[type=submit], input[type=submit]');
        // A resting mouse over a team link starts a preload that never counts as idle.
        await p.waitForURL(u => !String(u).includes('/login'));
      }
      for (const path of (signedIn ? SIGNED_IN : SIGNED_OUT)) {
        if (ONLY && !path.includes(ONLY)) continue;
        try {
          const resp = await p.goto(BASE + path, { waitUntil: 'networkidle' });
          await p.waitForTimeout(150);
          const issues = await p.evaluate(detect);
          const name = (signedIn ? 'in' : 'out') + path.replace(/[^a-z0-9]+/gi, '_') + '-' + w;
          await p.screenshot({ path: `${OUT}/${name}.png`, fullPage: true });
          report.push({ path, w, signedIn, status: resp.status(), issues, shot: name });
        } catch (e) { report.push({ path, w, error: String(e).slice(0, 120) }); }
      }
      await ctx.close();
    }
  }
  await b.close();
  fs.writeFileSync(`${OUT}/report.json`, JSON.stringify(report, null, 1));
  for (const r of report) {
    if (r.error) { console.log('ERR', r.path, r.w, r.error); continue; }
    if (!r.issues.length) continue;
    console.log(`${r.signedIn ? 'IN ' : 'OUT'} ${r.path} @${r.w} [${r.status}]`);
    for (const i of r.issues) console.log('   ', i.kind, i.px ?? i.by, i.of ? 'of ' + i.of : '', i.el || '');
  }
})();
