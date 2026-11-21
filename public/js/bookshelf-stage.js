/**
 * Escola da Emma - Estante de descobertas
 * Um livro por categoria. O livro sai da estante, abre a capa e as descobertas viram páginas.
 * Exposição global: window.EscolaBookshelf
 */
(function () {
  'use strict';

  const CATEGORY_DEFAULTS = {
    cozinha: { name: 'Mistérios da Cozinha', color: '#8a2f2a' },
    espaco: { name: 'Céu & Espaço', color: '#2f3e66' },
    natureza: { name: 'Reino Natural', color: '#3c5a28' },
    invencoes: { name: 'Física & Invenções', color: '#7a5412' }
  };
  const BOOK_HEIGHT_FACTORS = [0.86, 0.78, 0.9, 0.82, 0.88, 0.8];
  const PERSPECTIVE = 2400;
  let active = null;
  let busy = false;
  let refreshPending = false;
  const byId = (id) => document.getElementById(id);
  const play = (animation) => new Promise(resolve => animation.eventCallback('onComplete', () => resolve()));

  function colorFromKey(key) {
    const hue = String(key).split('').reduce((sum, char) => sum + char.charCodeAt(0), 0) % 360;
    return `hsl(${hue} 38% 30%)`;
  }

  function groupReportsByCategory() {
    const { State } = window.EscolaApp;
    const groups = new Map(Object.entries(CATEGORY_DEFAULTS).map(([key, base]) => [key, { key, ...base, reports: [] }]));
    [...State.reports].reverse().forEach(report => {
      const key = report.category || 'natureza';
      if (!groups.has(key)) groups.set(key, { key, name: report.categoryNome || key, color: colorFromKey(key), reports: [] });
      groups.get(key).reports.push(report);
    });
    return [...groups.values()];
  }

  function buildSpineHTML(group, index) {
    const { escapeHtml } = window.EscolaApp;
    const count = group.reports.length;
    const width = count ? Math.min(190, 100 + count * 16) : 72;
    const factor = BOOK_HEIGHT_FACTORS[index % BOOK_HEIGHT_FACTORS.length];
    return `<button type="button" class="book-spine${count ? '' : ' is-empty'}" data-key="${escapeHtml(group.key)}" ${count ? '' : 'disabled'}
      style="--book-color:${group.color}; --book-w:${width}px; --book-k:${factor};"
      aria-label="${escapeHtml(group.name)}: ${count} ${count === 1 ? 'descoberta' : 'descobertas'}">
      <span class="spine-band"></span><span class="spine-title">${escapeHtml(group.name)}</span>
      <span class="spine-count">${count}</span></button>`;
  }

  function renderShelf() {
    const bookcase = byId('bookcase');
    if (!bookcase) return;
    const groups = groupReportsByCategory();
    const hint = window.EscolaApp.State.reports.length ? '' : '<p class="shelf-hint">Publique o primeiro mini-relatório e o livro da categoria ganha vida.</p>';
    bookcase.innerHTML = `<div class="shelf-level">${groups.map(buildSpineHTML).join('')}</div><div class="shelf-board"></div>${hint}`;
    if (active) bookcase.querySelector(`[data-key="${CSS.escape(active.key)}"]`)?.style.setProperty('visibility', 'hidden');
  }

  function buildReaderHTML(group) {
    const { State, escapeHtml } = window.EscolaApp;
    return `<div class="reader-backdrop"></div>
      <div class="book-open" style="--book-color:${group.color};">
        <div class="book-face face-left"></div><div class="book-gutter"></div><div class="book-face face-right"></div>
      </div>
      <div class="book-cover" style="--book-color:${group.color};">
        <div class="cover-front">
          <div class="cover-art"><span class="cover-ornament"></span><h3>${escapeHtml(group.name)}</h3>
            <p>Descobertas de ${escapeHtml(State.student.name || 'Emma')}</p><span class="cover-ornament"></span></div>
          <div class="fly-spine"><span class="spine-title">${escapeHtml(group.name)}</span></div>
        </div>
        <div class="cover-back"></div>
      </div>
      <div class="reader-controls">
        <button type="button" class="btn-icon-soft" id="btn-book-prev">◀ Página anterior</button>
        <span class="page-indicator-pill" id="book-page-indicator"></span>
        <button type="button" class="btn-icon-soft" id="btn-book-next">Próxima página ▶</button>
        <button type="button" class="btn-icon-soft btn-book-close" id="btn-book-close">Guardar na estante</button>
      </div>`;
  }

  function mountPage(faceEl, pageHTML) {
    faceEl.innerHTML = pageHTML;
    window.EscolaBookPages.fitPageContent(faceEl.firstElementChild);
  }

  function currentSpread() {
    return window.EscolaBookPages.buildSpread(active.reports[active.index], active.index);
  }

  function updateControls() {
    const total = active.reports.length;
    byId('book-page-indicator').textContent = `Descoberta ${active.index + 1} de ${total}`;
    byId('btn-book-prev').disabled = active.index <= 0;
    byId('btn-book-next').disabled = active.index >= total - 1;
  }

  function mountCurrentSpread() {
    const reader = byId('book-reader');
    const spread = currentSpread();
    mountPage(reader.querySelector('.face-left'), spread.left);
    mountPage(reader.querySelector('.face-right'), spread.right);
    window.EscolaBookPages.bindPageActions(reader.querySelector('.book-open'), refreshActiveBook);
    updateControls();
  }

  function localRect(element, reader) {
    const rect = element.getBoundingClientRect(), base = reader.getBoundingClientRect();
    return { left: rect.left - base.left, top: rect.top - base.top, width: rect.width, height: rect.height };
  }

  function flyCoverFromShelf(spine, reader) {
    const gsap = window.gsap, cover = reader.querySelector('.book-cover');
    const from = localRect(spine, reader), to = localRect(reader.querySelector('.face-right'), reader);
    gsap.set(cover, { ...from, transformPerspective: PERSPECTIVE });
    gsap.set(reader.querySelector('.cover-art'), { opacity: 0 });
    gsap.set(reader.querySelector('.book-open'), { opacity: 0 });
    spine.style.visibility = 'hidden';
    window.EscolaApp.Sound.playPaperRustle('focus');
    const timeline = gsap.timeline()
      .to(reader.querySelector('.reader-backdrop'), { opacity: 1, duration: 0.4 }, 0)
      .to(cover, { y: -16, scale: 1.04, duration: 0.25, ease: 'power2.out' }, 0)
      .to(cover, { ...to, y: 0, scale: 1, duration: 0.7, ease: 'power2.inOut' }, 0.25)
      .to(reader.querySelector('.fly-spine'), { opacity: 0, duration: 0.3 }, 0.45)
      .to(reader.querySelector('.cover-art'), { opacity: 1, duration: 0.3 }, 0.45)
      .set(reader.querySelector('.book-open'), { opacity: 1 }, 0.95);
    return play(timeline);
  }

  function swingCoverOpen(reader) {
    const gsap = window.gsap, cover = reader.querySelector('.book-cover');
    mountPage(reader.querySelector('.cover-back'), currentSpread().left);
    window.EscolaApp.Sound.playPaperRustle('reveal');
    gsap.set(cover, { transformOrigin: 'left center' });
    return play(gsap.to(cover, { rotationY: -180, duration: 0.9, ease: 'power2.inOut' }));
  }

  async function openBook(key) {
    const group = groupReportsByCategory().find(item => item.key === key);
    const spine = byId('bookcase').querySelector(`[data-key="${CSS.escape(key)}"]`);
    if (!group || !group.reports.length || !spine || busy || !window.gsap) return;
    busy = true;
    active = { ...group, index: 0 };
    const reader = byId('book-reader');
    reader.innerHTML = buildReaderHTML(group);
    reader.hidden = false;
    mountCurrentSpread();
    reader.querySelector('.face-left').style.visibility = 'hidden';
    await flyCoverFromShelf(spine, reader);
    await swingCoverOpen(reader);
    reader.querySelector('.face-left').style.visibility = '';
    reader.querySelector('.book-cover').style.visibility = 'hidden';
    window.gsap.fromTo(reader.querySelector('.reader-controls'), { opacity: 0, y: 12 }, { opacity: 1, y: 0, duration: 0.3 });
    busy = false;
  }

  function buildLeaf(direction, nextIndex, reader) {
    const leaf = document.createElement('div');
    leaf.className = `book-leaf leaf-${direction > 0 ? 'right' : 'left'}`;
    leaf.innerHTML = '<div class="book-face leaf-front"></div><div class="book-face leaf-back"></div>';
    const current = currentSpread();
    const target = window.EscolaBookPages.buildSpread(active.reports[nextIndex], nextIndex);
    mountPage(leaf.querySelector('.leaf-front'), direction > 0 ? current.right : current.left);
    mountPage(leaf.querySelector('.leaf-back'), direction > 0 ? target.left : target.right);
    reader.querySelector('.book-open').appendChild(leaf);
    return { leaf, target };
  }

  async function turnPage(direction) {
    const nextIndex = active ? active.index + direction : -1;
    if (busy || !active || nextIndex < 0 || nextIndex >= active.reports.length) return;
    busy = true;
    const reader = byId('book-reader'), gsap = window.gsap;
    const { leaf, target } = buildLeaf(direction, nextIndex, reader);
    const underFace = reader.querySelector(direction > 0 ? '.face-right' : '.face-left');
    mountPage(underFace, direction > 0 ? target.right : target.left);
    window.EscolaApp.Sound.playPaperRustle('fold');
    gsap.set(leaf, { transformPerspective: PERSPECTIVE, transformOrigin: direction > 0 ? 'left center' : 'right center' });
    await play(gsap.to(leaf, { rotationY: direction > 0 ? -180 : 180, duration: 0.8, ease: 'power2.inOut' }));
    active.index = nextIndex;
    mountCurrentSpread();
    leaf.remove();
    busy = false;
    if (refreshPending) refreshActiveBook();
  }

  function closeCoverOntoBook(reader) {
    const gsap = window.gsap, cover = reader.querySelector('.book-cover');
    mountPage(reader.querySelector('.cover-back'), currentSpread().left);
    reader.querySelector('.face-left').style.visibility = 'hidden';
    gsap.set(cover, { visibility: 'visible', rotationY: -180 });
    window.EscolaApp.Sound.playPaperRustle('fold');
    return play(gsap.to(cover, { rotationY: 0, duration: 0.8, ease: 'power2.inOut' }));
  }

  function flyCoverBackToShelf(reader, spine) {
    const gsap = window.gsap, cover = reader.querySelector('.book-cover');
    const to = localRect(spine, reader);
    window.EscolaApp.Sound.playPaperRustle('focus');
    const timeline = gsap.timeline()
      .to(reader.querySelector('.fly-spine'), { opacity: 1, duration: 0.3 }, 0.1)
      .to(cover, { ...to, duration: 0.65, ease: 'power2.inOut' }, 0)
      .to(reader.querySelector('.reader-backdrop'), { opacity: 0, duration: 0.4 }, 0.3);
    return play(timeline);
  }

  async function closeBook() {
    if (busy || !active) return;
    busy = true;
    const reader = byId('book-reader'), key = active.key;
    window.gsap.to(reader.querySelector('.reader-controls'), { opacity: 0, duration: 0.2 });
    await closeCoverOntoBook(reader);
    reader.querySelector('.book-open').style.visibility = 'hidden';
    const spine = byId('bookcase').querySelector(`[data-key="${CSS.escape(key)}"]`);
    if (spine) await flyCoverBackToShelf(reader, spine);
    reader.hidden = true;
    reader.innerHTML = '';
    active = null;
    busy = false;
    renderShelf();
  }

  function refreshActiveBook() {
    if (!active) return;
    if (busy) { refreshPending = true; return; }
    refreshPending = false;
    const group = groupReportsByCategory().find(item => item.key === active.key);
    if (!group || !group.reports.length) {
      byId('book-reader').hidden = true;
      active = null;
      return renderShelf();
    }
    active.reports = group.reports;
    active.index = Math.min(active.index, group.reports.length - 1);
    mountCurrentSpread();
  }

  function render() {
    if (busy && active) refreshPending = true;
    else renderShelf();
    refreshActiveBook();
  }

  function setupBookshelfListeners() {
    byId('bookcase')?.addEventListener('click', event => {
      const spine = event.target.closest('.book-spine');
      if (spine) openBook(spine.dataset.key);
    });
    byId('book-reader')?.addEventListener('click', event => {
      const button = event.target.closest('button');
      if (button?.id === 'btn-book-prev') turnPage(-1);
      else if (button?.id === 'btn-book-next') turnPage(1);
      else if (button?.id === 'btn-book-close') closeBook();
    });
    document.addEventListener('keydown', event => {
      if (!active || event.target.closest('textarea, input')) return;
      if (event.key === 'ArrowRight') turnPage(1);
      else if (event.key === 'ArrowLeft') turnPage(-1);
      else if (event.key === 'Escape') closeBook();
    });
  }

  window.EscolaBookshelf = { render, setupBookshelfListeners };
})();
