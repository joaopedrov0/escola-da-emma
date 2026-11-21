/**
 * Escola da Emma - Escrever carta (window.EscolaLettersCompose)
 * Caixa de materiais em abas (para quem, papel, tinta, letra, selo), escrita sobre a folha e envio animado:
 * dobra, envelope, cera derretida, selo postal e voo para fora da cena.
 */

(function () {
  'use strict';

  const MAX_STICKERS = 6;
  const TABS = [['para', 'Para'], ['papel', 'Papel'], ['tinta', 'Tinta'], ['letra', 'Letra'], ['adesivo', 'Adesivos'], ['selo', 'Selo']];

  let host = null, sending = false, activeTab = 'para', armedSticker = null;
  let choice = { toCharacterId: 'professora_emma', paperStyle: 'caderno', inkId: null, fontId: null, stampId: 'selo_lupa', stickers: [] };
  let draft = { subject: '', body: '' };

  const byId = id => document.getElementById(id);
  const esc = value => window.EscolaApp.escapeHtml(value);
  const Catalog = () => window.EscolaLettersCatalog;
  const play = timeline => new Promise(resolve => {
    timeline.eventCallback('onComplete', resolve);
    timeline.eventCallback('onReverseComplete', resolve);
  });

  const isStampUnlocked = stamp => window.EscolaLettersUnlocks.isUnlocked(stamp.unlock);

  function lockState(unlock) {
    const Unlocks = window.EscolaLettersUnlocks;
    if (Unlocks.isUnlocked(unlock)) return { cls: '', attrs: '' };
    return { cls: 'is-locked', attrs: `data-hint="${esc(Unlocks.describeUnlock(unlock))}" aria-disabled="true"` };
  }

  function getAuthorName() {
    const { State } = window.EscolaApp;
    return State.currentAccount?.name || State.student.name || 'Exploradora';
  }

  function effectiveInkId() { return choice.inkId || Catalog().PAPERS[choice.paperStyle].defaultInk; }
  function effectiveFontId() { return choice.fontId || Catalog().PAPERS[choice.paperStyle].defaultFont; }

  function buildCharacterPanel() {
    const { Sprites } = window.EscolaApp;
    return window.EscolaSprites.getAllCharacters().map(meta => `<button type="button" class="char-pick ${meta.id === choice.toCharacterId ? 'is-selected' : ''}" data-char="${esc(meta.id)}" aria-pressed="${meta.id === choice.toCharacterId}">
      <span class="char-avatar" style="--char-bg:${esc(meta.bgAccent)}">${Sprites.getCharacterSVG(meta.id, meta.defaultExpression)}</span><b>${esc(meta.name)}</b></button>`).join('');
  }

  function buildPaperPanel() {
    return Object.entries(Catalog().PAPERS).map(([key, paper]) => { const lock = lockState(paper.unlock); return `<button type="button" class="paper-swatch ${lock.cls} ${key === choice.paperStyle ? 'is-selected' : ''}" data-paper="${key}" ${lock.attrs} aria-pressed="${key === choice.paperStyle}">
      <span class="swatch-sheet paper-${key}"><i class="sheet-paper"></i></span><b>${paper.label}</b></button>`; }).join('');
  }

  function buildInkPanel() {
    const selected = effectiveInkId();
    return Object.entries(Catalog().INKS).map(([key, ink]) => { const lock = lockState(ink.unlock); return `<button type="button" class="ink-dot ${lock.cls} ${key === selected ? 'is-selected' : ''}" data-ink="${key}" ${lock.attrs} style="--dot:${ink.color}" aria-label="${ink.label}" aria-pressed="${key === selected}"></button>`; }).join('')
      + `<p class="panel-note">${esc(Catalog().INKS[selected].label)}</p>`;
  }

  function buildFontPanel() {
    const selected = effectiveFontId();
    return Object.entries(Catalog().FONTS).map(([key, font]) => { const lock = lockState(font.unlock); return `<button type="button" class="font-pick ${lock.cls} ${key === selected ? 'is-selected' : ''}" data-font="${key}" ${lock.attrs} aria-pressed="${key === selected}">
      <span style="font-family:${font.family};font-size:${(21 * font.scale).toFixed(1)}px">Olá, cientista!</span><small>${font.label}</small></button>`; }).join('');
  }

  function buildStickerPanel() {
    return window.EscolaLettersStickers.buildStickerPanelHTML({ armedId: armedSticker, placedCount: choice.stickers.length, maxCount: MAX_STICKERS });
  }

  function buildStampPanel() {
    const Art = window.EscolaLettersArt;
    return Art.STAMP_CATALOG.map(stamp => {
      const unlocked = isStampUnlocked(stamp), selected = stamp.id === choice.stampId && unlocked;
      return `<button type="button" class="album-slot ${unlocked ? '' : 'is-locked'} ${selected ? 'is-selected' : ''}" data-stamp-id="${stamp.id}" data-hint="${esc(window.EscolaLettersUnlocks.describeUnlock(stamp.unlock))}" aria-label="${esc(stamp.title)}${unlocked ? '' : ' (bloqueado)'}" aria-pressed="${selected}">
        ${Art.buildPostageStampSVG({ emblem: stamp.emblem, ink: stamp.ink, title: stamp.title, locked: !unlocked, size: 54 })}</button>`;
    }).join('');
  }

  function buildActivePanel() {
    const builders = { para: buildCharacterPanel, papel: buildPaperPanel, tinta: buildInkPanel, letra: buildFontPanel, adesivo: buildStickerPanel, selo: buildStampPanel };
    return `<div class="panel-grid panel-${activeTab}">${builders[activeTab]()}</div>`;
  }

  function buildComposeHTML() {
    const tabs = TABS.map(([key, label]) => `<button type="button" class="compose-tab ${key === activeTab ? 'is-active' : ''}" data-tab="${key}" role="tab" aria-selected="${key === activeTab}">${label}</button>`).join('');
    return `<aside class="compose-side"><div class="compose-tabs" role="tablist" aria-label="Materiais da carta">${tabs}</div>
        <div class="compose-panel" id="compose-panel">${buildActivePanel()}</div><p class="album-hint" id="album-hint" aria-live="polite"></p></aside>
      <div class="compose-stage" id="compose-stage"><div class="compose-sheet-holder" id="compose-sheet-holder"></div>
        <div class="compose-bar"><div class="reader-hint" id="compose-hint" aria-live="polite"></div><button type="button" class="mail-button" id="compose-send">Lacrar a carta</button></div></div>`;
  }

  function saveDraftFromInputs() {
    draft = { subject: byId('compose-subject')?.value ?? draft.subject, body: byId('compose-body')?.value ?? draft.body };
  }

  function buildSheetOptions() {
    return { paper: choice.paperStyle, inkId: effectiveInkId(), fontId: effectiveFontId(), toCharacterId: choice.toCharacterId, stickers: choice.stickers };
  }

  function renderComposerSheet() {
    saveDraftFromInputs();
    const holder = byId('compose-sheet-holder'), Art = window.EscolaLettersArt, stamp = Art.findStampById(choice.stampId);
    holder.innerHTML = window.EscolaLettersSheets.buildComposerSheetHTML(buildSheetOptions());
    refreshStickerMode();
    byId('compose-subject').value = draft.subject;
    byId('compose-body').value = draft.body;
    byId('compose-sign').innerHTML = `Com carinho, <b>${esc(getAuthorName())}</b>`;
    holder.querySelector('.sheet').insertAdjacentHTML('beforeend', `<div class="sheet-seal-slot">${Art.buildWaxSealSVG({ emblem: stamp.emblem, color: stamp.wax, seed: 'rascunho', size: 64 })}</div>`);
  }

  function refreshPanel() {
    byId('compose-panel').innerHTML = buildActivePanel();
    refreshStickerMode();
    host.querySelectorAll('.compose-tab').forEach(tab => {
      const active = tab.dataset.tab === activeTab;
      tab.classList.toggle('is-active', active);
      tab.setAttribute('aria-selected', String(active));
    });
  }

  function applyChoice(change, sound) {
    choice = { ...choice, ...change };
    const [soundMethod, soundArgument] = [].concat(sound);
    window.EscolaApp.Sound[soundMethod](soundArgument);
    refreshPanel();
    renderComposerSheet();
  }

  function pickStamp(slot) {
    const stamp = window.EscolaLettersArt.findStampById(slot.dataset.stampId);
    byId('album-hint').textContent = stamp.title;
    applyChoice({ stampId: stamp.id }, 'playWaxPress');
  }

  function showLockedHint(button) {
    window.EscolaApp.Sound.playClick();
    byId('album-hint').textContent = `Ainda bloqueado: ${button.dataset.hint}.`;
  }

  function refreshStickerMode() {
    const holder = byId('compose-sheet-holder');
    holder.classList.toggle('is-sticking-tab', activeTab === 'adesivo');
    holder.classList.toggle('is-armed', activeTab === 'adesivo' && Boolean(armedSticker));
  }

  function armStickerFromPanel(button) {
    window.EscolaApp.Sound.playClick();
    armedSticker = armedSticker === button.dataset.sticker ? null : button.dataset.sticker;
    refreshPanel();
  }

  function undoLastSticker() {
    choice = { ...choice, stickers: choice.stickers.slice(0, -1) };
    window.EscolaApp.Sound.playClick();
    refreshPanel();
    renderComposerSheet();
  }

  function pasteStickerAt(event) {
    const sheet = byId('compose-sheet-holder').querySelector('.sheet'), rect = sheet.getBoundingClientRect();
    const percent = (value, size) => Math.round(Math.min(94, Math.max(6, (value / size) * 100)) * 10) / 10;
    const sticker = { id: armedSticker, x: percent(event.clientX - rect.left, rect.width), y: percent(event.clientY - rect.top, rect.height), rot: Math.round((Math.random() * 2 - 1) * 14) };
    choice = { ...choice, stickers: [...choice.stickers, sticker] };
    window.EscolaApp.Sound.playPaperRub();
    refreshPanel();
    renderComposerSheet();
    const placed = byId('compose-sheet-holder').querySelectorAll('.letter-sticker');
    window.gsap?.from(placed[placed.length - 1], { scale: 1.7, opacity: 0, duration: 0.28, ease: 'back.out(1.8)' });
  }

  function handleSheetClick(event) {
    if (sending || activeTab !== 'adesivo') return;
    const placedEl = event.target.closest('.letter-sticker');
    if (placedEl && !armedSticker) {
      choice = { ...choice, stickers: choice.stickers.filter((_, index) => index !== Number(placedEl.dataset.index)) };
      window.EscolaApp.Sound.playClick();
      refreshPanel();
      return renderComposerSheet();
    }
    if (!armedSticker) return;
    if (choice.stickers.length >= MAX_STICKERS) return window.EscolaApp.showToast('A carta já está cheia de adesivos!');
    pasteStickerAt(event);
  }

  function handleComposeClick(event) {
    if (sending) return;
    const target = event.target.closest('button');
    if (!target) return;
    if (target.matches('.is-locked')) return showLockedHint(target);
    if (target.matches('.compose-tab')) { activeTab = target.dataset.tab; armedSticker = null; window.EscolaApp.Sound.playClick(); refreshPanel(); }
    else if (target.matches('.sticker-pick')) armStickerFromPanel(target);
    else if (target.id === 'sticker-undo') undoLastSticker();
    else if (target.matches('.char-pick')) applyChoice({ toCharacterId: target.dataset.char }, 'playClick');
    else if (target.matches('.paper-swatch')) applyChoice({ paperStyle: target.dataset.paper, inkId: null, fontId: null }, ['playPaperRustle', 'swap']);
    else if (target.matches('.ink-dot')) applyChoice({ inkId: target.dataset.ink }, ['playInkDrop', target.dataset.ink]);
    else if (target.matches('.font-pick')) applyChoice({ fontId: target.dataset.font }, 'playClick');
    else if (target.matches('.album-slot')) pickStamp(target);
    else if (target.id === 'compose-send') sendLetter();
  }

  function setControlsLocked(locked) {
    host.querySelectorAll('button, input, textarea').forEach(control => { control.disabled = locked; });
  }

  function buildDraftLetter(bodyText) {
    const { State } = window.EscolaApp, account = State.currentAccount, meta = window.EscolaSprites.getCharacterMeta(choice.toCharacterId);
    return {
      id: 'rascunho-' + Date.now(), status: 'aguardando', paperStyle: choice.paperStyle, stampId: choice.stampId, bodyText,
      toCharacterId: choice.toCharacterId, inkId: effectiveInkId(), fontId: effectiveFontId(), stickers: choice.stickers,
      subject: byId('compose-subject').value.trim() || `Carta para ${meta.name}`,
      authorName: getAuthorName(), authorAvatar: account?.avatar || '', createdAt: new Date().toISOString()
    };
  }

  function relativeRect(element, stage) {
    const rect = element.getBoundingClientRect(), base = stage.getBoundingClientRect();
    return { left: rect.left - base.left, top: rect.top - base.top, width: rect.width, height: rect.height };
  }

  async function foldSheetIntoPacket(stage, letter) {
    const Sheets = window.EscolaLettersSheets, gsap = window.gsap, holder = byId('compose-sheet-holder');
    holder.innerHTML = Sheets.buildChildSheetHTML(letter);
    const sheet = holder.querySelector('.sheet');
    Sheets.fitSheetText(sheet);
    const place = relativeRect(sheet, stage), wrap = Sheets.buildFoldWrap(sheet);
    Object.assign(wrap.style, { position: 'absolute', left: `${place.left}px`, top: `${place.top}px`, zIndex: 9 });
    stage.appendChild(wrap);
    holder.innerHTML = '';
    window.EscolaApp.Sound.playPaperRustle('fold');
    await play(Sheets.createFoldTimeline(gsap, wrap));
    return wrap;
  }

  async function placePrepareEnvelope(stage, letter) {
    const gsap = window.gsap;
    stage.insertAdjacentHTML('beforeend', window.EscolaLettersEnvelope.buildEnvelopeHTML(letter, 'pesquisadora'));
    const env = stage.querySelector('.env');
    env.classList.add('is-back');
    gsap.set(env.querySelector('.env-flap'), { transformPerspective: 900, rotationX: 180, zIndex: 1 });
    env.querySelector('.env-seal').style.visibility = 'hidden';
    await play(gsap.from(env, { yPercent: 70, opacity: 0, duration: 0.55, ease: 'back.out(1.2)' }));
    return env;
  }

  async function slideLetterIntoEnvelope(wrap, env) {
    const gsap = window.gsap, envRect = env.getBoundingClientRect(), wrapRect = wrap.getBoundingClientRect();
    await play(gsap.to(wrap, { x: envRect.left + envRect.width / 2 - (wrapRect.left + wrapRect.width / 2), y: envRect.top - (wrapRect.top + wrapRect.height / 2), duration: 0.6, ease: 'power2.inOut' }));
    const rect = wrap.getBoundingClientRect(), container = env.querySelector('.env-sheets'), base = container.getBoundingClientRect();
    gsap.set(wrap, { clearProps: 'all' });
    Object.assign(wrap.style, { position: 'absolute', left: `${rect.left - base.left}px`, top: `${rect.top - base.top}px`, zIndex: 'auto' });
    container.appendChild(wrap);
    window.EscolaApp.Sound.playPaperRustle('fold');
    await play(gsap.to(wrap, { y: envRect.height / 2 + 6, duration: 0.5, ease: 'power2.in' }));
  }

  async function closeFlap(env) {
    const flap = env.querySelector('.env-flap');
    flap.style.zIndex = 6;
    window.EscolaApp.Sound.playPaperRustle('fold');
    await play(window.gsap.to(flap, { rotationX: 0, duration: 0.5, ease: 'power2.inOut' }));
  }

  function waitForWaxSeal(stage, env, stamp, letter) {
    const rect = relativeRect(env, stage);
    return new Promise(resolve => {
      window.EscolaSealGame.start({
        host: stage, centerX: rect.left + rect.width * 0.5, centerY: rect.top + rect.height * 0.58, size: rect.width * 0.24,
        color: stamp.wax, emblem: stamp.emblem, seed: letter.id + 'w', onStamped: pad => resolve(pad)
      });
    });
  }

  async function flipAndStamp(env, pad) {
    const gsap = window.gsap, front = env.querySelector('.env-face-front');
    const stampEl = front.querySelector('.env-stamp'), postmark = front.querySelector('.env-postmark');
    env.querySelector('.env-seal').style.visibility = 'visible';
    pad.remove();
    gsap.set(stampEl, { opacity: 0, scale: 2.2, rotation: 14 });
    gsap.set(postmark, { opacity: 0 });
    await play(gsap.timeline()
      .to(env, { scaleX: 0, duration: 0.16, ease: 'power1.in', onComplete: () => env.classList.remove('is-back') })
      .to(env, { scaleX: 1, duration: 0.22, ease: 'power1.out' }));
    window.EscolaApp.Sound.playPaperRub();
    await play(gsap.timeline().to(stampEl, { opacity: 1, scale: 1, rotation: 3.5, duration: 0.26, ease: 'back.in(1.6)' }).to(postmark, { opacity: 0.9, duration: 0.35 }, '-=0.05'));
  }

  async function flyAwayFromScene(env, stage) {
    const gsap = window.gsap, stageRect = stage.getBoundingClientRect();
    window.EscolaApp.Sound.playWhoosh();
    await play(gsap.timeline()
      .to(env, { y: '+=18', rotation: 3, duration: 0.2, ease: 'power1.out' })
      .to(env, { x: stageRect.width * 0.55, y: -stageRect.height * 1.15, scale: 0.35, rotation: -24, duration: 0.85, ease: 'power2.in' }));
    env.remove();
    window.EscolaStudioStage?.launchCelebrationConfetti?.();
    window.EscolaApp.Sound.playCelebration();
  }

  function buildPayload(letter) {
    const stamp = window.EscolaLettersArt.findStampById(letter.stampId), account = window.EscolaApp.State.currentAccount;
    return {
      authorId: account?.id || 'acc-pesquisadora', authorName: letter.authorName, authorAvatar: letter.authorAvatar, subject: letter.subject, bodyText: letter.bodyText,
      paperStyle: letter.paperStyle, inkId: letter.inkId, fontId: letter.fontId, toCharacterId: letter.toCharacterId, stickers: letter.stickers, stampId: stamp.id, stampIcon: '', stampTitle: stamp.title
    };
  }

  function abortSending(message) {
    sending = false;
    window.EscolaApp.showToast(message);
    show(host);
  }

  async function sendLetter() {
    if (sending) return;
    const bodyText = byId('compose-body').value.trim(), { API, showToast, applySchoolState } = window.EscolaApp;
    if (!bodyText) return showToast('Escreva sua mensagem antes de lacrar a carta!');
    sending = true;
    saveDraftFromInputs();
    setControlsLocked(true);
    byId('compose-send').style.visibility = 'hidden';
    const stage = byId('compose-stage'), letter = buildDraftLetter(bodyText), stamp = window.EscolaLettersArt.findStampById(choice.stampId);
    const wrap = await foldSheetIntoPacket(stage, letter), env = await placePrepareEnvelope(stage, letter);
    await slideLetterIntoEnvelope(wrap, env);
    await closeFlap(env);
    byId('compose-hint').textContent = 'Segure o selo para derreter a cera!';
    const request = API.createLetter(buildPayload(letter)).then(res => res, err => err);
    const pad = await waitForWaxSeal(stage, env, stamp, letter);
    byId('compose-hint').textContent = '';
    await flipAndStamp(env, pad);
    const result = await request;
    if (result instanceof Error) { env.remove(); return abortSending(result.message || 'Não deu para enviar a carta.'); }
    await flyAwayFromScene(env, stage);
    if (result?.state) applySchoolState(result.state);
    draft = { subject: '', body: '' };
    sending = false;
    window.EscolaLettersDesk.setMode('mesa');
    showToast('Carta enviada! A resposta vai chegar na mesa.');
  }

  function ensureChoiceUnlocked() {
    const Unlocks = window.EscolaLettersUnlocks, { PAPERS, INKS, FONTS } = Catalog();
    if (!Unlocks.isUnlocked(PAPERS[choice.paperStyle]?.unlock)) choice.paperStyle = 'caderno';
    if (choice.inkId && !Unlocks.isUnlocked(INKS[choice.inkId]?.unlock)) choice.inkId = null;
    if (choice.fontId && !Unlocks.isUnlocked(FONTS[choice.fontId]?.unlock)) choice.fontId = null;
    if (!isStampUnlocked(window.EscolaLettersArt.findStampById(choice.stampId))) choice.stampId = 'selo_lupa';
    choice.stickers = choice.stickers.filter(sticker => Unlocks.isUnlocked(Catalog().STICKERS[sticker.id]?.unlock));
  }

  function show(container) {
    host = container;
    sending = false;
    ensureChoiceUnlocked();
    if (!window.EscolaSprites.getAllCharacters().some(meta => meta.id === choice.toCharacterId)) choice.toCharacterId = 'professora_emma';
    container.innerHTML = buildComposeHTML();
    renderComposerSheet();
    if (!container.dataset.bound) {
      container.addEventListener('click', handleComposeClick);
      container.addEventListener('click', event => { if (event.target.closest('#compose-sheet-holder')) handleSheetClick(event); });
      container.dataset.bound = '1';
    }
  }

  window.EscolaLettersCompose = { show, isSending: () => sending };
})();
