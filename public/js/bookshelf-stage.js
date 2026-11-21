/**
 * Escola da Emma - Estante de descobertas
 * Um livro por categoria. O livro sai da estante, abre a capa e as descobertas viram páginas.
 * Exposição global: window.EscolaBookshelf
 */
(function () {
  'use strict';

  const BOOK_HEIGHT_FACTORS = [0.86, 0.78, 0.9, 0.82, 0.88, 0.8];
  const BOOK_LEANS = [0, -2.6, 0, 1.9, 0, -1.2];
  const PERSPECTIVE = 2400;
  let active = null;
  let busy = false;
  let refreshPending = false;
  let shelfPage = 0;
  const SHELF_GAP = 24;
  const byId = (id) => document.getElementById(id);
  const play = (animation) => new Promise(resolve => animation.eventCallback('onComplete', () => resolve()));

  function colorFromKey(key) {
    const hue = String(key).split('').reduce((sum, char) => sum + char.charCodeAt(0), 0) % 360;
    return `hsl(${hue} 38% 30%)`;
  }

  function groupReportsByCategory() {
    const { State } = window.EscolaApp;
    const groups = new Map(window.EscolaCategories.getAllCategories().map(category => [category.id, { key: category.id, name: category.name, color: category.color, reports: [] }]));
    [...State.reports].reverse().forEach(report => {
      const key = report.category || 'natureza';
      if (!groups.has(key)) groups.set(key, { key, name: report.categoryNome || key, color: colorFromKey(key), reports: [] });
      groups.get(key).reports.push(report);
    });
    return [...groups.values()];
  }

  const bookWidth = group => (group.reports.length ? Math.min(190, 100 + group.reports.length * 16) : 72);

  function packBooksIntoShelves(groups, shelfWidth) {
    const usable = Math.max(300, shelfWidth - 110), shelves = [[]];
    let used = 0;
    groups.forEach((group, index) => {
      const width = bookWidth(group) + SHELF_GAP;
      if (shelves[shelves.length - 1].length && used + width > usable) { shelves.push([]); used = 0; }
      shelves[shelves.length - 1].push({ group, index });
      used += width;
    });
    return shelves;
  }

  function renderShelfSwitch(shelfCount) {
    const control = byId('shelf-switch');
    if (!control) return;
    control.hidden = shelfCount < 2;
    control.innerHTML = shelfCount < 2 ? '' : `<button type="button" class="btn-icon-soft" data-shelf="-1" ${shelfPage === 0 ? 'disabled' : ''}>▲ Prateleira de cima</button>
      <span class="page-indicator-pill">Prateleira ${shelfPage + 1} de ${shelfCount}</span>
      <button type="button" class="btn-icon-soft" data-shelf="1" ${shelfPage >= shelfCount - 1 ? 'disabled' : ''}>▼ Prateleira de baixo</button>`;
  }

  function switchShelf(direction) {
    if (busy || active) return;
    const before = shelfPage;
    shelfPage += direction;
    renderShelf();
    if (shelfPage === before) return;
    window.EscolaApp.Sound.playBookSound('slide');
    window.gsap?.fromTo(byId('bookcase').querySelector('.shelf-level'), { y: direction * 46, opacity: 0 }, { y: 0, opacity: 1, duration: 0.4, ease: 'power2.out' });
  }

  function buildSpineHTML(group, index) {
    const { escapeHtml } = window.EscolaApp;
    const count = group.reports.length;
    const width = bookWidth(group);
    const factor = BOOK_HEIGHT_FACTORS[index % BOOK_HEIGHT_FACTORS.length];
    return `<button type="button" class="book-spine${count ? '' : ' is-empty'}" data-key="${escapeHtml(group.key)}" ${count ? '' : 'disabled'}
      style="--book-color:${group.color}; --book-w:${width}px; --book-k:${factor}; --lean:${BOOK_LEANS[index % BOOK_LEANS.length]}deg;"
      aria-label="${escapeHtml(group.name)}: ${count} ${count === 1 ? 'descoberta' : 'descobertas'}">
      <span class="spine-hub"></span><span class="spine-hub is-thin"></span>
      <span class="spine-label"><span class="spine-title">${escapeHtml(group.name)}</span></span>
      <span class="spine-hub is-thin"></span><span class="spine-hub"></span>
      <span class="spine-count">${count}</span></button>`;
  }

  function renderShelf() {
    const bookcase = byId('bookcase');
    if (!bookcase) return;
    window.EscolaBookArt?.applyBookTextures?.();
    window.EscolaApp.Sound.preloadMailSounds();
    const shelves = packBooksIntoShelves(groupReportsByCategory(), bookcase.clientWidth || window.innerWidth * 0.9);
    shelfPage = Math.max(0, Math.min(shelfPage, shelves.length - 1));
    renderShelfSwitch(shelves.length);
    const hint = window.EscolaApp.State.reports.length ? '' : '<p class="shelf-hint">Publique o primeiro mini-relatório e o livro da categoria ganha vida.</p>';
    bookcase.innerHTML = `<div class="shelf-level">${shelves[shelfPage].map(({ group, index }) => buildSpineHTML(group, index)).join('')}</div><div class="shelf-board"></div>${hint}`;
    if (active) bookcase.querySelector(`[data-key="${CSS.escape(active.key)}"]`)?.style.setProperty('visibility', 'hidden');
  }

  function buildCoverArtHTML(group) {
    const { State, escapeHtml } = window.EscolaApp;
    return `<div class="cover-art"><span class="cover-ornament"></span><h3>${escapeHtml(group.name)}</h3>
      <p>Descobertas de ${escapeHtml(State.student.name || 'Emma')}</p><span class="cover-ornament"></span></div>`;
  }

  function buildReaderHTML(group) {
    const { escapeHtml } = window.EscolaApp;
    return `<div class="reader-backdrop"></div>
      <div class="book-open" style="--book-color:${group.color};">
        <div class="case-half case-left"></div><div class="case-half case-right"></div>
        <div class="book-face face-left"></div><div class="book-gutter"></div><div class="book-face face-right"></div>
        <div class="book-cover"><div class="cover-front">${buildCoverArtHTML(group)}</div><div class="cover-back"></div></div>
      </div>
      <div class="book-flyer" style="--book-color:${group.color};">
        <div class="flyer-box"><div class="box-front"><div class="box-front-inner">${buildCoverArtHTML(group)}</div></div>
          <div class="box-spine book-spine"></div></div>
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

  function measureBookGeometry(reader) {
    const face = reader.querySelector('.face-right').getBoundingClientRect(), base = reader.getBoundingClientRect();
    return { pageWidth: face.width, pageHeight: face.height, left: face.left - base.left - face.width / 2, top: face.top - base.top };
  }

  function spinePose(spine, reader, geometry) {
    const rect = spine.getBoundingClientRect(), base = reader.getBoundingClientRect();
    return {
      scale: rect.height / geometry.pageHeight, width: rect.width, lean: parseFloat(spine.style.getPropertyValue('--lean')) || 0,
      x: rect.left - base.left + rect.width / 2 - (geometry.left + geometry.pageWidth / 2),
      y: rect.top - base.top + rect.height / 2 - (geometry.top + geometry.pageHeight / 2)
    };
  }

  function placeFlyer(reader, geometry, pose, spine) {
    const gsap = window.gsap, flyer = reader.querySelector('.book-flyer'), box = reader.querySelector('.flyer-box');
    const boxWidth = geometry.pageWidth * pose.scale, boxHeight = geometry.pageHeight * pose.scale;
    Object.assign(flyer.style, {
      left: `${geometry.left + (geometry.pageWidth - boxWidth) / 2}px`, top: `${geometry.top + (geometry.pageHeight - boxHeight) / 2}px`,
      width: `${boxWidth}px`, height: `${boxHeight}px`, visibility: 'visible'
    });
    flyer.style.setProperty('--depth', `${pose.width}px`);
    Object.assign(reader.querySelector('.box-front-inner').style, { width: `${geometry.pageWidth}px`, height: `${geometry.pageHeight}px`, transform: `scale(${pose.scale})` });
    reader.querySelector('.box-spine').innerHTML = spine.innerHTML;
    gsap.set(box, { transformPerspective: PERSPECTIVE, rotationY: 90, rotationZ: pose.lean, z: -boxWidth / 2, scale: 1, x: pose.x, y: pose.y });
    return box;
  }

  function flyBookFromShelf(spine, reader, geometry) {
    const gsap = window.gsap, pose = spinePose(spine, reader, geometry), box = placeFlyer(reader, geometry, pose, spine);
    gsap.set(reader.querySelector('.book-open'), { x: -geometry.pageWidth / 2, opacity: 0 });
    gsap.set(reader.querySelector('.case-left'), { opacity: 0 });
    spine.style.visibility = 'hidden';
    const finalPose = { x: 0, rotationZ: 0, scale: 1 / pose.scale, rotationY: 0, z: -pose.width / pose.scale / 2, duration: 1.15, ease: 'sine.inOut' };
    const timeline = gsap.timeline()
      .to(reader.querySelector('.reader-backdrop'), { opacity: 1, duration: 0.5 }, 0)
      .to(box, { y: pose.y - 22, duration: 0.35, ease: 'sine.out' }, 0)
      .to(box, finalPose, 0.3)
      .call(() => window.EscolaApp.Sound.playBookSound('slide'), null, 0.05)
      .to(box, { y: 0, duration: 1.15, ease: 'power2.inOut' }, 0.35)
      .fromTo(reader.querySelector('.box-front'), { opacity: 0 }, { opacity: 1, duration: 0.25 }, 0.4)
      .to(reader.querySelector('.book-open'), { opacity: 1, duration: 0.2 }, 1.3);
    return play(timeline);
  }

  function swingCoverOpen(reader) {
    const gsap = window.gsap, cover = reader.querySelector('.book-cover');
    mountPage(reader.querySelector('.cover-back'), currentSpread().left);
    gsap.set(cover, { visibility: 'visible', transformPerspective: PERSPECTIVE, transformOrigin: 'left center', rotationY: 0 });
    reader.querySelector('.book-flyer').style.visibility = 'hidden';
    const timeline = gsap.timeline({ delay: 0.4 })
      .call(() => window.EscolaApp.Sound.playBookSound('open'), null, 0)
      .to(cover, { rotationY: -180, duration: 1.15, ease: 'power1.inOut' }, 0)
      .to(reader.querySelector('.book-open'), { x: 0, duration: 1.15, ease: 'power2.inOut' }, 0)
      .to(reader.querySelector('.case-left'), { opacity: 1, duration: 0.6, ease: 'power1.in' }, 0.25);
    return play(timeline);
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
    const geometry = measureBookGeometry(reader);
    active.geometry = geometry;
    await flyBookFromShelf(spine, reader, geometry);
    window.EscolaApp.Sound.playBookSound('place');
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
    window.EscolaApp.Sound.playBookSound('flip', 0.8, 'center');
    gsap.set(leaf, { transformPerspective: PERSPECTIVE, transformOrigin: direction > 0 ? 'left center' : 'right center' });
    await play(gsap.to(leaf, { rotationY: direction > 0 ? -180 : 180, duration: 0.8, ease: 'power2.inOut' }));
    active.index = nextIndex;
    mountCurrentSpread();
    leaf.remove();
    busy = false;
    if (refreshPending) refreshActiveBook();
  }

  function closeCoverOntoBook(reader, geometry) {
    const gsap = window.gsap, cover = reader.querySelector('.book-cover');
    mountPage(reader.querySelector('.cover-back'), currentSpread().left);
    reader.querySelector('.face-left').style.visibility = 'hidden';
    gsap.set(cover, { visibility: 'visible', rotationY: -180 });
    window.EscolaApp.Sound.playBookSound('close', 0.8, 'end');
    const timeline = gsap.timeline()
      .to(cover, { rotationY: 0, duration: 0.8, ease: 'power2.inOut' }, 0)
      .to(reader.querySelector('.book-open'), { x: -geometry.pageWidth / 2, duration: 0.8, ease: 'power2.inOut' }, 0)
      .to(reader.querySelector('.case-left'), { opacity: 0, duration: 0.4 }, 0.3);
    return play(timeline);
  }

  function flyBookBackToShelf(reader, spine, geometry) {
    const gsap = window.gsap, pose = spinePose(spine, reader, geometry), box = placeFlyer(reader, geometry, pose, spine);
    reader.querySelector('.book-open').style.visibility = 'hidden';
    gsap.set(box, { rotationY: 0, rotationZ: 0, z: -pose.width / pose.scale / 2, scale: 1 / pose.scale, x: 0, y: 0 });
    const timeline = gsap.timeline()
      .call(() => window.EscolaApp.Sound.playBookSound('slide', 1.05, 'end'), null, 0.2)
      .to(box, { y: '-=18', duration: 0.25, ease: 'sine.out' }, 0)
      .to(box, { x: pose.x, rotationZ: pose.lean, scale: 1, rotationY: 90, z: -geometry.pageWidth * pose.scale / 2, duration: 1.05, ease: 'sine.inOut' }, 0.2)
      .to(box, { y: pose.y, duration: 1.05, ease: 'power2.inOut' }, 0.25)
      .to(reader.querySelector('.reader-backdrop'), { opacity: 0, duration: 0.5 }, 0.75);
    return play(timeline);
  }

  async function closeBook() {
    if (busy || !active) return;
    busy = true;
    const reader = byId('book-reader'), key = active.key, geometry = active.geometry;
    window.gsap.to(reader.querySelector('.reader-controls'), { opacity: 0, duration: 0.2 });
    await closeCoverOntoBook(reader, geometry);
    reader.querySelector('.book-cover').style.visibility = 'hidden';
    const spine = byId('bookcase').querySelector(`[data-key="${CSS.escape(key)}"]`);
    if (spine) await flyBookBackToShelf(reader, spine, geometry);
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
    byId('shelf-switch')?.addEventListener('click', event => {
      const button = event.target.closest('[data-shelf]');
      if (button) switchShelf(Number(button.dataset.shelf));
    });
    window.addEventListener('resize', () => { if (!busy && !active && byId('screen-encyclopedia')?.classList.contains('active')) renderShelf(); });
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
