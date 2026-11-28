/* Interactive reader for "Wolves, Sheep, and Symmetry".
 * Everything it needs is in window.MONOGRAPH_DATA (web/data.js); KaTeX and Mermaid come from a CDN
 * and the page degrades gracefully without them. */
(function () {
  'use strict';

  const D = window.MONOGRAPH_DATA;
  const items = D.registry.items;
  const byId = Object.fromEntries(items.map((i) => [i.id, i]));
  const lean = Object.fromEntries(D.manifest.mappings.map((m) => [m.latex_id, m]));
  const upstream = {};
  const downstream = {};
  D.graph.edges.forEach((e) => {
    (upstream[e.target] = upstream[e.target] || []).push(e.source);
    (downstream[e.source] = downstream[e.source] || []).push(e.target);
  });
  const TYPE_LABEL = { definition: 'Definition', axiom: 'Axiom', lemma: 'Lemma', theorem: 'Theorem', corollary: 'Corollary' };

  const $ = (sel, root) => (root || document).querySelector(sel);
  const hasKatex = () => typeof window.katex !== 'undefined';
  const hasMermaid = () => typeof window.mermaid !== 'undefined';
  const esc = (s) => String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');
  const unescapeHtml = (s) => {
    const t = document.createElement('textarea');
    t.innerHTML = s;
    return t.value;
  };
  const refCode = (id) => id.replace(':', '--');
  const refDecode = (code) => code.replace('--', ':');

  /* ------------------------------------------------------------------ math */

  // Symbols introduced by definitions become hoverable inside rendered formulas (\htmlData).
  const SYM_MAP = new Map();
  items.forEach((it) => {
    if (it.type !== 'definition') return;
    (it.symbols_introduced || []).forEach((sym) => {
      const s = sym.trim();
      if (s.replace(/\s/g, '').length >= 3 && !SYM_MAP.has(s)) SYM_MAP.set(s, it.id);
    });
  });
  const NOTATION = D.notation || {};
  Object.entries(NOTATION).forEach(([id, n]) => { if (!SYM_MAP.has(n.tex)) SYM_MAP.set(n.tex, id); });
  const SYM_RE = SYM_MAP.size
    ? new RegExp(
        [...SYM_MAP.keys()]
          .sort((a, b) => b.length - a.length)
          .map((s) => s.replace(/[.*+?^${}()|[\]\\]/g, '\\$&') + (/[A-Za-z]$/.test(s) && s.startsWith('\\') ? '(?![A-Za-z])' : ''))
          .join('|'),
        'g'
      )
    : null;

  function decorate(tex, selfId) {
    if (!SYM_RE) return tex;
    return tex.replace(SYM_RE, (m) => {
      const id = SYM_MAP.get(m);
      return id && id !== selfId ? '\\htmlData{ref=' + refCode(id) + '}{' + m + '}' : m;
    });
  }

  function texToHtml(tex, display, selfId) {
    const t = decorate(tex, selfId);
    try {
      return window.katex.renderToString(t, {
        displayMode: display,
        throwOnError: false,
        strict: 'ignore',
        macros: Object.assign({}, D.macros),
        trust: (ctx) => ctx.command === '\\htmlData',
      });
    } catch (e) {
      return '<code class="math-fallback">' + esc(tex) + '</code>';
    }
  }

  const MATH_RE = /\\\[([\s\S]+?)\\\]|(\\begin\{(align\*|gather\*|align|gather)\}[\s\S]+?\\end\{\3\})|\$([^$]+?)\$/g;

  /** Replace every math segment of an HTML/TeX string by rendered KaTeX (or fallback code). */
  function renderMath(src, opts) {
    const o = opts || {};
    return src.replace(MATH_RE, (m, disp, env, _name, inline) => {
      const tex = disp !== undefined ? disp : env !== undefined ? env : inline;
      const display = disp !== undefined || env !== undefined;
      const raw = o.unescape ? unescapeHtml(tex) : tex;
      if (!hasKatex()) return '<code class="math-fallback">' + esc(raw) + '</code>';
      return texToHtml(raw, display, o.selfId);
    });
  }

  /* ------------------------------------------------------------ components */

  function refLink(id) {
    const it = byId[id];
    if (!it) return '<span class="unresolved">' + esc(id) + '</span>';
    return '<span class="ref-link" data-ref-id="' + id + '" tabindex="0">' + it.number + '</span>';
  }

  function leanPill(id, long) {
    const m = lean[id];
    if (!m) return '';
    const title = esc(m.lean_decl + ' (' + m.file + ':' + m.line + ')');
    if (m.status === 'verified_zero_sorry') {
      return '<span class="lean-pill" title="' + title + '">&#10003; ' + (long ? 'Verified in Lean 4' : 'Lean 4') + '</span>';
    }
    if (m.status === 'hypothesis') {
      return '<span class="lean-pill plain" title="' + title + '">Hypothesis field in Lean 4</span>';
    }
    return '<span class="lean-pill plain" title="' + title + '">Defined in Lean 4</span>';
  }


  /* ------------------------------------------------------------ Lean code */

  const LEAN = D.lean || { repo: '', snippets: {}, items: {} };
  const LEAN_KEYWORDS = new Set((
    'theorem lemma def abbrev structure inductive instance class where deriving namespace end open import section variable universe ' +
    'noncomputable private protected set_option extends fun match with if then else let have show from at in by do ' +
    'exact refine simp simp_all rw intro rintro obtain cases rcases induction apply use constructor left right omega ' +
    'decide rfl exists ext funext congr subst contradiction by_contra by_cases split_ifs push unfold calc'
  ).split(' '));
  const LEAN_RE = /(\/-[\s\S]*?-\/)|(--[^\n]*)|("(?:[^"\\]|\\.)*")|(\b\d+(?:\.\d+)?\b)|([A-Za-z_][A-Za-z_0-9'.!?]*)|([\s\S])/g;

  /** Tiny Lean 4 highlighter: comments, strings, numbers and keywords. No dependency, no parsing. */
  function highlightLean(code) {
    let out = '';
    code.replace(LEAN_RE, (m, block, line, str, num, word) => {
      const t = esc(m);
      if (block) out += '<span class="lc-doc">' + t + '</span>';
      else if (line) out += '<span class="lc-cmt">' + t + '</span>';
      else if (str) out += '<span class="lc-str">' + t + '</span>';
      else if (num) out += '<span class="lc-num">' + t + '</span>';
      else if (word && LEAN_KEYWORDS.has(word)) out += '<span class="lc-kw">' + t + '</span>';
      else out += t;
      return '';
    });
    return out;
  }

  function leanUrl(sn) {
    return LEAN.repo + '/blob/main/lean/' + sn.file + '#L' + sn.start + (sn.end > sn.start ? '-L' + sn.end : '');
  }

  function leanFold(id) {
    const keys = LEAN.items[id] || [];
    if (!keys.length) return '';
    const blocks = keys
      .map((k) => {
        const sn = LEAN.snippets[k];
        return (
          '<pre class="lean-code"><code>' + highlightLean(sn.code) + '</code></pre>' +
          '<a class="lean-src" href="' + esc(leanUrl(sn)) + '" target="_blank" rel="noopener">' +
          esc(sn.file) + ', lines ' + sn.start + '&ndash;' + sn.end + ' on GitHub &rarr;</a>'
        );
      })
      .join('');
    return '<details class="lean-fold"><summary>Show Lean code</summary>' + blocks + '</details>';
  }

  function fitchHtml(it) {
    if (!it.proof_lines || !it.proof_lines.length) return '';
    const rows = it.proof_lines
      .map((l) => {
        const bars = '<span class="fscope">' + '<i></i>'.repeat(l.depth) + '</span>';
        const formula = hasKatex()
          ? texToHtml(l.formula, false, it.id)
          : '<code class="math-fallback">' + esc(l.formula) + '</code>';
        return (
          '<div class="fline"><span class="fnum">' + esc(l.n) + '.</span>' + bars +
          '<span class="fformula">' + formula + '</span>' +
          '<span class="fjust">' + renderMath(l.just, { unescape: true }) + '</span></div>'
        );
      })
      .join('');
    return '<div class="fitch-title">Fitch proof</div><div class="fitch">' + rows + '</div>';
  }

  function formalHtml(block) {
    const it = byId[block.id];
    const uses = it.dependencies.length
      ? '<span class="fuses">&#9665; ' + it.dependencies.map(refLink).join('') + '</span>'
      : '';
    const title = it.title ? '<span class="ftitle">(' + renderMath(it.title) + ')</span>' : '';
    const m = lean[it.id];
    return (
      '<article class="formal ' + it.type + '" id="item-' + esc(it.id) + '" data-boxtitle="' + esc(block.title || '') + '">' +
      '<header><span class="ftype">' + TYPE_LABEL[it.type] + ' ' + it.number + '.</span>' + title + uses + '</header>' +
      (it.plain_summary ? '<p class="fsummary">' + esc(it.plain_summary) + '</p>' : '') +
      '<div class="fstatement">' + renderMath(it.latex_body, { selfId: it.id }) + '</div>' +
      '<div class="fmeta">' + leanPill(it.id, true) + (m ? '<code>' + esc(m.lean_decl) + '</code>' : '') + '</div>' +
      leanFold(it.id) +
      fitchHtml(it) +
      '</article>'
    );
  }

  function blockHtml(b) {
    switch (b.t) {
      case 'h2': return '<h2' + (b.id ? ' id="' + esc(b.id) + '"' : '') + '>' + renderMath(b.html, { unescape: true }) + '</h2>';
      case 'h3': return '<h3>' + renderMath(b.html, { unescape: true }) + '</h3>';
      case 'h4': return '<h4>' + renderMath(b.html, { unescape: true }) + '</h4>';
      case 'p': return '<p>' + renderMath(b.html, { unescape: true }) + '</p>';
      case 'math': return '<div class="math-block">' + renderMath('\\[' + b.tex + '\\]') + '</div>';
      case 'list': {
        const tag = b.ordered ? 'ol' : 'ul';
        return '<' + tag + '>' + b.items.map((x) => '<li>' + renderMath(x, { unescape: true }) + '</li>').join('') + '</' + tag + '>';
      }
      case 'table':
        return (
          '<div class="table-wrap"><table class="dict"><thead><tr>' +
          b.head.map((c) => '<th>' + renderMath(c, { unescape: true }) + '</th>').join('') +
          '</tr></thead><tbody>' +
          b.rows.map((r) => '<tr>' + r.map((c) => '<td>' + renderMath(c, { unescape: true }) + '</td>').join('') + '</tr>').join('') +
          '</tbody></table></div>'
        );
      case 'figure':
        return (
          '<figure class="sketch"><img src="' + esc(b.src) + '" alt="' + esc(b.alt) + '">' +
          '<figcaption>' + renderMath(b.caption, { unescape: true }) + '</figcaption></figure>'
        );
      case 'sketch':
        return '<aside class="sketchalong"><strong>Grab a pencil</strong> ' + renderMath(b.html, { unescape: true }) + '</aside>';
      case 'hint':
        return '<p class="proofhint">&#9656; ' + renderMath(b.html, { unescape: true }) + '</p>';
      case 'formal': return formalHtml(b);
      default: return '';
    }
  }

  function renderChapter(ch) {
    const num = ch.number ? '<span class="chnum">' + ch.number + '</span>' : '';
    return (
      '<section id="' + ch.id + '"><h1>' + num + renderMath(ch.title, { unescape: true }) + '</h1>' +
      ch.blocks.map(blockHtml).join('') + '</section>'
    );
  }

  function buildReader() {
    $('#reader').innerHTML = D.content.chapters.map(renderChapter).join('');
  }

  /* ------------------------------------------------------------ navigation */

  function buildNav() {
    const nav = $('#chapter-nav');
    nav.innerHTML = D.content.chapters
      .map((ch) => {
        const own = items.filter((i) => i.chapter === ch.number && ch.number > 0);
        const label = ch.number ? ch.number + '. ' : '';
        const links = own
          .map(
            (i) =>
              '<a href="#item-' + i.id + '" data-item="' + i.id + '"' +
              (lean[i.id] && lean[i.id].status === 'verified_zero_sorry' ? ' class="verified"' : '') +
              '><span class="num">' + i.number + '</span>' + esc(TYPE_LABEL[i.type][0] + ': ') + renderMath(i.title || i.id) + '</a>'
          )
          .join('');
        return (
          '<details data-ch="' + ch.id + '"><summary><a href="#' + ch.id + '" class="chlink">' +
          label + renderMath(ch.title, { unescape: true }) + '</a></summary>' + links + '</details>'
        );
      })
      .join('');
    nav.querySelectorAll('summary a').forEach((a) => {
      a.style.padding = '0';
      a.style.display = 'inline';
    });
  }

  function setupSearch() {
    const input = $('#search');
    const box = $('#search-results');
    const haystack = items.map((i) => ({
      id: i.id,
      text: [i.number, i.id, i.title, i.plain_summary, (i.symbols_introduced || []).join(' '), TYPE_LABEL[i.type]]
        .join(' ').toLowerCase(),
    }));
    input.addEventListener('input', () => {
      const q = input.value.trim().toLowerCase();
      if (!q) { box.hidden = true; box.innerHTML = ''; return; }
      const hits = haystack.filter((h) => q.split(/\s+/).every((w) => h.text.includes(w))).slice(0, 25);
      box.hidden = false;
      box.innerHTML = hits.length
        ? hits.map((h) => {
            const it = byId[h.id];
            return '<a class="hit" href="#item-' + h.id + '">' + TYPE_LABEL[it.type] + ' ' + it.number + ' <small>' + renderMath(it.title || '') + '</small></a>';
          }).join('')
        : '<em>No match</em>';
    });
    box.addEventListener('click', (e) => { if (e.target.closest('.hit')) showView('reading'); });
  }

  /* ---------------------------------------------------------- hover cards */

  const cards = []; // cards[level] = {el, id, pinned}
  let hideTimer = null;
  let showTimer = null;

  function cardElement(level) {
    if (level === 0) return $('#hover-card');
    const el = document.createElement('div');
    el.className = 'hover-card';
    el.setAttribute('role', 'tooltip');
    el.hidden = true;
    document.body.appendChild(el);
    return el;
  }

  function notationCard(id) {
    const n = NOTATION[id];
    const example = n.example ? '<p class="hc-summary">For example: ' + renderMath(esc(n.example), { unescape: true, selfId: id }) + '</p>' : '';
    return (
      '<div class="hc-head"><span class="hc-type">Notation</span>' +
      '<span class="hc-title">' + renderMath('$' + n.tex + '$', { selfId: id }) + ' &nbsp;' + esc(n.name) + '</span>' +
      '<button type="button" class="hc-close" aria-label="Close">&times;</button></div>' +
      '<div class="hc-body hc-plain">' + renderMath(esc(n.meaning), { unescape: true, selfId: id }) + '</div>' +
      example +
      '<a class="hc-go" href="#' + esc(n.see) + '">Where the book explains it: section ' + esc(n.see_number) + ' &rarr;</a>'
    );
  }

  function cardContent(id) {
    if (NOTATION[id]) return notationCard(id);
    const it = byId[id];
    const deps = it.dependencies.length
      ? '<div class="hc-deps">Depends on: ' + it.dependencies.map(refLink).join('') + '</div>'
      : '<div class="hc-deps">Depends on: nothing (a starting point)</div>';
    const m = lean[id];
    return (
      '<div class="hc-head"><span class="hc-type">' + TYPE_LABEL[it.type] + ' ' + it.number + '</span>' +
      '<span class="hc-title">' + renderMath(it.title || '') + '</span>' +
      '<button type="button" class="hc-close" aria-label="Close">&times;</button></div>' +
      '<div class="hc-body">' + renderMath(it.latex_body, { selfId: id }) + '</div>' +
      (it.plain_summary ? '<p class="hc-summary">' + esc(it.plain_summary) + '</p>' : '') +
      '<div class="hc-foot">' + leanPill(id, true) + (m ? '<code>' + esc(m.lean_decl) + '</code>' : '') + '</div>' +
      leanFold(id) +
      deps + '<a class="hc-go" href="#item-' + id + '" data-go="' + id + '">Go to statement &rarr;</a>'
    );
  }

  function place(card, anchor) {
    card.hidden = false;
    const r = anchor.getBoundingClientRect();
    const cw = card.offsetWidth;
    const ch = card.offsetHeight;
    const vw = window.innerWidth;
    const vh = window.innerHeight;
    let top;
    let where = 'below';
    if (r.bottom + ch + 14 <= vh) top = r.bottom + 9;
    else if (r.top - ch - 14 >= 0) { top = r.top - ch - 9; where = 'above'; }
    else top = Math.max(8, Math.min(vh - ch - 8, r.bottom + 9));
    const center = r.left + r.width / 2;
    const left = Math.max(8, Math.min(vw - cw - 8, center - cw / 2));
    card.style.left = left + 'px';
    card.style.top = top + 'px';
    card.style.zIndex = String(60 + cards.indexOf(cards.find((c) => c.el === card)));
    card.dataset.place = where;
    card.style.setProperty('--arrow-x', Math.max(16, Math.min(cw - 16, center - left)) + 'px');
  }

  function closeFrom(level, includePinned) {
    for (let l = cards.length - 1; l >= level; l--) {
      if (!cards[l]) continue;
      if (cards[l].pinned && !includePinned) continue;
      cards[l].el.hidden = true;
      cards[l].el.classList.remove('pinned');
      if (l > 0) cards[l].el.remove();
      cards.splice(l, 1);
    }
  }

  function levelOf(anchor) {
    const host = anchor.closest('.hover-card');
    if (!host) return 0;
    return Math.max(0, cards.findIndex((c) => c.el === host)) + 1;
  }

  function showCard(id, anchor) {
    if (!byId[id] && !NOTATION[id]) return;
    const level = levelOf(anchor);
    if (cards[level] && cards[level].id === id && !cards[level].el.hidden) { place(cards[level].el, anchor); return; }
    closeFrom(level + 1, true);
    if (cards[level]) closeFrom(level, true);
    const el = cardElement(level);
    cards[level] = { el, id, pinned: false, anchor };
    el.innerHTML = cardContent(id);
    place(el, anchor);
  }

  function scheduleHide() {
    clearTimeout(hideTimer);
    hideTimer = setTimeout(() => closeFrom(0, false), 260);
  }

  function anchorId(target) {
    const ref = target.closest('.ref-link');
    if (ref) return { id: ref.dataset.refId, el: ref };
    const sym = target.closest('.katex [data-ref]');
    if (sym) return { id: refDecode(sym.getAttribute('data-ref')), el: sym };
    return null;
  }

  function setupHover() {
    document.addEventListener('mouseover', (e) => {
      if (e.target.closest('.hover-card')) clearTimeout(hideTimer);
      const a = anchorId(e.target);
      if (!a) return;
      clearTimeout(hideTimer);
      clearTimeout(showTimer);
      showTimer = setTimeout(() => showCard(a.id, a.el), 120);
    });
    document.addEventListener('mouseout', (e) => {
      if (anchorId(e.target) || e.target.closest('.hover-card')) {
        clearTimeout(showTimer);
        scheduleHide();
      }
    });
    document.addEventListener('focusin', (e) => {
      const a = anchorId(e.target);
      if (a) showCard(a.id, a.el);
    });
    document.addEventListener('focusout', (e) => { if (anchorId(e.target)) scheduleHide(); });
    document.addEventListener('keydown', (e) => {
      if (e.key === 'Escape') closeFrom(0, true);
      if (e.key === 'Enter') {
        const a = anchorId(e.target);
        if (a) togglePin(a.id, a.el);
      }
    });
    document.addEventListener('click', (e) => {
      const close = e.target.closest('.hc-close');
      if (close) {
        const host = close.closest('.hover-card');
        const lvl = cards.findIndex((c) => c.el === host);
        closeFrom(Math.max(0, lvl), true);
        return;
      }
      const go = e.target.closest('.hc-go');
      if (go) { closeFrom(0, true); showView('reading'); return; }
      const a = anchorId(e.target);
      if (a) { togglePin(a.id, a.el); return; }
      if (!e.target.closest('.hover-card')) closeFrom(0, true);
    });
  }

  // Opening the Lean code inside a hover card pins the card, so it does not vanish while the code is read,
  // and re-places it because its height changed. `toggle` does not bubble, hence the capture phase.
  document.addEventListener('toggle', (e) => {
    const fold = e.target;
    if (!fold.matches || !fold.matches('details.lean-fold')) return;
    const host = fold.closest('.hover-card');
    const c = host && cards.find((x) => x && x.el === host);
    if (!c) return;
    if (fold.open) { c.pinned = true; host.classList.add('pinned'); }
    place(host, c.anchor);
  }, true);

  function togglePin(id, anchor) {
    showCard(id, anchor);
    const lvl = levelOf(anchor);
    const c = cards[lvl];
    if (!c) return;
    c.pinned = !c.pinned;
    c.el.classList.toggle('pinned', c.pinned);
  }

  /* ----------------------------------------------------------- graph view */

  let graphRendered = false;
  let zoom = 1;
  let focused = null;
  const nodeEls = new Map();
  const edgeEls = [];

  function closure(id, rel) {
    const seen = new Set();
    const stack = [id];
    while (stack.length) {
      const cur = stack.pop();
      (rel[cur] || []).forEach((n) => { if (!seen.has(n)) { seen.add(n); stack.push(n); } });
    }
    return seen;
  }

  function graphFallback() {
    $('#graph-container').innerHTML =
      '<div class="graph-fallback"><p>Mermaid is not available, so the graph is shown as a list (' + D.graph.nodes.length +
      ' items, ' + D.graph.edges.length + ' dependencies).</p><ul>' +
      D.graph.nodes.map((n) => '<li>' + refLink(n.id) + ' ' + esc(TYPE_LABEL[n.type]) + ' &larr; ' +
        ((upstream[n.id] || []).map(refLink).join(', ') || 'nothing') + '</li>').join('') + '</ul></div>';
  }

  function isDark() { return document.documentElement.dataset.theme === 'dark'; }

  async function renderGraph() {
    const host = $('#graph-container');
    if (!hasMermaid()) { graphFallback(); graphRendered = true; return; }
    window.mermaid.initialize({
      startOnLoad: false,
      theme: isDark() ? 'dark' : 'default',
      securityLevel: 'strict',
      maxTextSize: 400000,
      flowchart: { useMaxWidth: false, htmlLabels: true, curve: 'basis' },
    });
    try {
      const { svg } = await window.mermaid.render('dag-svg-' + Date.now(), D.mermaid);
      host.innerHTML = svg;
    } catch (err) {
      graphFallback();
      graphRendered = true;
      return;
    }
    nodeEls.clear();
    edgeEls.length = 0;
    const toId = {};
    D.graph.nodes.forEach((n) => { toId[n.id.replace(/:/g, '_')] = n.id; });
    host.querySelectorAll('g.node').forEach((g) => {
      const m = /flowchart-(.+)-\d+$/.exec(g.id);
      if (!m || !toId[m[1]]) return;
      const id = toId[m[1]];
      g.dataset.nodeId = id;
      nodeEls.set(id, g);
      g.addEventListener('click', (ev) => { ev.stopPropagation(); focusNode(id); });
      g.addEventListener('mouseenter', () => { clearTimeout(hideTimer); showTimer = setTimeout(() => showCard(id, g), 200); });
      g.addEventListener('mouseleave', () => { clearTimeout(showTimer); scheduleHide(); });
    });
    host.querySelectorAll('path.flowchart-link').forEach((p) => {
      // edge ids look like "<svg>-L_<source>_<target>_<n>"; node ids may contain underscores
      const m = /-L_(.+)_\d+$/.exec(p.id);
      if (!m) return;
      const mid = m[1];
      for (const [key, src] of Object.entries(toId)) {
        if (mid.startsWith(key + '_') && toId[mid.slice(key.length + 1)]) {
          edgeEls.push({ el: p, source: src, target: toId[mid.slice(key.length + 1)] });
          break;
        }
      }
    });
    host.addEventListener('click', () => focusNode(null));
    graphRendered = true;
    fitZoom();
  }

  function naturalWidth() {
    const svg = $('#graph-container svg');
    return svg ? svg.viewBox.baseVal.width : 1;
  }

  function fitZoom() {
    const host = $('#graph-container');
    zoom = Math.max(0.3, Math.min(1, (host.clientWidth - 24) / naturalWidth()));
    applyZoom();
    host.scrollTo(0, 0);
  }

  function focusNode(id) {
    const host = $('#graph-container');
    focused = id === focused ? null : id;
    nodeEls.forEach((g) => g.classList.remove('hl-focus', 'hl-up', 'hl-down'));
    edgeEls.forEach((e) => e.el.classList.remove('hl-up', 'hl-down'));
    host.classList.toggle('has-focus', !!focused);
    const info = $('#graph-info');
    if (!focused) {
      info.innerHTML = 'Click a node to highlight everything it depends on and everything that depends on it.';
      return;
    }
    const up = closure(focused, upstream);
    const down = closure(focused, downstream);
    nodeEls.get(focused).classList.add('hl-focus');
    up.forEach((n) => nodeEls.get(n) && nodeEls.get(n).classList.add('hl-up'));
    down.forEach((n) => nodeEls.get(n) && nodeEls.get(n).classList.add('hl-down'));
    edgeEls.forEach((e) => {
      const inUp = (up.has(e.source) || e.source === focused) && (up.has(e.target) || e.target === focused);
      const inDown = (down.has(e.target) || e.target === focused) && (down.has(e.source) || e.source === focused);
      if (inUp) e.el.classList.add('hl-up');
      if (inDown) e.el.classList.add('hl-down');
    });
    const it = byId[focused];
    const m = lean[focused];
    info.innerHTML =
      '<strong>' + TYPE_LABEL[it.type] + ' ' + it.number + '</strong> ' + renderMath(it.title || '') + ' ' + leanPill(focused, true) +
      '<br>' + esc(it.plain_summary || '') +
      '<br>Upstream: ' + up.size + ' &middot; Downstream: ' + down.size +
      (m ? ' &middot; <code>' + esc(m.lean_decl) + '</code>' : '') +
      ' &middot; <a href="#item-' + focused + '" data-open="' + focused + '">Open statement</a>';
  }

  function applyZoom() {
    const svg = $('#graph-container svg');
    if (!svg) return;
    const vb = svg.viewBox.baseVal;
    svg.style.width = vb.width * zoom + 'px';
    svg.style.height = vb.height * zoom + 'px';
  }

  function setupGraphControls() {
    $('#graph-zoom-in').addEventListener('click', () => { zoom = Math.min(3, zoom * 1.25); applyZoom(); });
    $('#graph-zoom-out').addEventListener('click', () => { zoom = Math.max(0.3, zoom / 1.25); applyZoom(); });
    $('#graph-reset').addEventListener('click', () => { focusNode(null); fitZoom(); });
    $('#graph-info').addEventListener('click', (e) => {
      if (e.target.closest('[data-open]')) showView('reading');
    });
  }

  /* ---------------------------------------------------------------- views */

  function showView(view) {
    const graph = view === 'graph';
    $('#reader').hidden = graph;
    $('#graph-view').hidden = !graph;
    $('#view-reading').classList.toggle('active', !graph);
    $('#view-graph').classList.toggle('active', graph);
    $('#view-reading').setAttribute('aria-pressed', String(!graph));
    $('#view-graph').setAttribute('aria-pressed', String(graph));
    closeFrom(0, true);
    if (graph && !graphRendered) renderGraph();
  }

  function setTheme(theme) {
    document.documentElement.dataset.theme = theme;
    try { localStorage.setItem('theme', theme); } catch (e) { /* storage unavailable */ }
    if (graphRendered && hasMermaid()) { graphRendered = false; focused = null; if (!$('#graph-view').hidden) renderGraph(); }
  }

  function setupChrome() {
    $('#view-reading').addEventListener('click', () => showView('reading'));
    $('#view-graph').addEventListener('click', () => { showView('graph'); history.replaceState(null, '', '#graph'); });
    $('#theme-toggle').addEventListener('click', () => setTheme(isDark() ? 'light' : 'dark'));
    $('#menu-toggle').addEventListener('click', () => {
      const layout = $('#layout');
      layout.classList.toggle('no-sidebar');
      $('#menu-toggle').setAttribute('aria-expanded', String(!layout.classList.contains('no-sidebar')));
    });
    window.addEventListener('hashchange', route);
    document.addEventListener('click', (e) => {
      const a = e.target.closest('a[href^="#item-"], a[href^="#ch-"]');
      if (a && !$('#graph-view').hidden) showView('reading');
    });
  }

  function route() {
    const h = location.hash.slice(1);
    if (h === 'graph') { showView('graph'); return; }
    if (h) {
      showView('reading');
      const el = document.getElementById(h);
      if (el) el.scrollIntoView();
    }
  }

  /* ----------------------------------------------------------------- init */

  function init() {
    let theme = 'light';
    try { theme = localStorage.getItem('theme') || (window.matchMedia('(prefers-color-scheme: dark)').matches ? 'dark' : 'light'); } catch (e) { /* default */ }
    document.documentElement.dataset.theme = theme;
    if (!hasKatex() || !hasMermaid()) $('#offline-notice').hidden = false;
    buildReader();
    buildNav();
    setupSearch();
    setupHover();
    setupGraphControls();
    setupChrome();
    route();
    document.documentElement.dataset.ready = 'true';
  }

  init();
})();
