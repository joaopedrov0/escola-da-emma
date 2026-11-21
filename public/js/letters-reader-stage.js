/**
 * Escola da Emma - Leitor de cartas (window.EscolaLettersReader)
 * Sequência: o envelope voa para o centro, vira, o selo de cera estala, a aba abre,
 * a carta sai dobrada e desdobra em três. Tudo dentro da cena, sem rolagem.
 */

(function () {
  'use strict';

  const CRUMB_COUNT = 10;
  let active = null, busy = false;

  const byId = id => document.getElementById(id);
  const getLetters = () => window.EscolaApp.State.letters || [];
  const play = timeline => new Promise(resolve => timeline.eventCallback('onComplete', resolve));

  function buildReaderShell() {
    const reader = byId('mail-reader');
    reader.innerHTML = `<div class="reader-stage" id="reader-stage"></div>
      <div class="reader-bar"><div class="reader-hint" id="reader-hint" aria-live="polite"></div>
        <div class="reader-actions" id="reader-actions"><button type="button" class="mail-button is-leather" id="reader-close">Guardar na mesa</button></div></div>`;
    byId('reader-close').addEventListener('click', close);
    reader.addEventListener('click', event => { if (event.target === reader) close(); });
    return reader;
  }

  function setHint(text) {
    const hint = byId('reader-hint');
    if (hint) hint.textContent = text;
  }

  function flyEnvelopeToCenter(slot, env) {
    const from = slot.getBoundingClientRect(), to = env.getBoundingClientRect();
    const tilt = parseFloat(getComputedStyle(slot).getPropertyValue('--tilt')) || 0;
    return play(window.gsap.fromTo(env,
      { x: from.left + from.width / 2 - (to.left + to.width / 2), y: from.top + from.height / 2 - (to.top + to.height / 2), scale: from.width / to.width, rotation: tilt },
      { x: 0, y: 0, scale: 1, rotation: 0, duration: 0.6, ease: 'power3.out' }));
  }

  function flipEnvelopeToBack(env) {
    return play(window.gsap.timeline()
      .to(env, { scaleX: 0, duration: 0.16, ease: 'power1.in', onComplete: () => env.classList.add('is-back') })
      .to(env, { scaleX: 1, duration: 0.22, ease: 'power1.out' }));
  }

  function spawnWaxCrumbs(stage, originRect, color) {
    const stageRect = stage.getBoundingClientRect(), centerX = originRect.left - stageRect.left + originRect.width / 2, centerY = originRect.top - stageRect.top + originRect.height / 2;
    for (let i = 0; i < CRUMB_COUNT; i++) {
      const crumb = document.createElement('div'), size = 6 + Math.random() * 9, angle = Math.random() * Math.PI * 2, force = 50 + Math.random() * 90;
      crumb.className = 'wax-crumb';
      crumb.style.cssText = `left:${centerX}px;top:${centerY}px;width:${size}px;height:${size * 0.8}px;background:${color};box-shadow:inset -2px -2px 3px rgba(0,0,0,.4)`;
      stage.appendChild(crumb);
      window.gsap.to(crumb, { x: Math.cos(angle) * force, y: Math.sin(angle) * force + 70, rotation: Math.random() * 360, opacity: 0, duration: 0.9, ease: 'power2.out', onComplete: () => crumb.remove() });
    }
  }

  function breakWaxSeal(env, stage, color) {
    const seal = env.querySelector('.env-seal'), svg = seal.querySelector('svg'), gsap = window.gsap;
    seal.classList.remove('seal-glow');
    window.EscolaApp.Sound.playWaxCrack();
    spawnWaxCrumbs(stage, seal.getBoundingClientRect(), color);
    return play(gsap.timeline()
      .set(svg.querySelector('.seal-crack'), { opacity: 1 })
      .to(svg, { scale: 1.12, duration: 0.07, svgOrigin: '50 50' })
      .to(svg.querySelector('.seal-half-a'), { x: -26, y: -8, rotation: -16, opacity: 0, duration: 0.5, ease: 'power2.out', svgOrigin: '50 50' }, '>')
      .to(svg.querySelector('.seal-half-b'), { x: 24, y: 14, rotation: 13, opacity: 0, duration: 0.5, ease: 'power2.out', svgOrigin: '50 50' }, '<')
      .to(svg.querySelector('.seal-crack'), { opacity: 0, duration: 0.2 }, '<'));
  }

  function openEnvelopeFlap(env) {
    const flap = env.querySelector('.env-flap'), gsap = window.gsap;
    window.EscolaApp.Sound.playPaperRustle('reveal');
    return play(gsap.timeline()
      .to(flap, { transformPerspective: 900, rotationX: 180, duration: 0.5, ease: 'power2.inOut' })
      .call(() => { flap.style.zIndex = 1; }, null, 0.25));
  }

  function buildRealSheets(letter, role) {
    const Sheets = window.EscolaLettersSheets, stage = byId('reader-stage'), holder = document.createElement('div');
    holder.className = 'reader-sheets';
    const parts = letter.direction === 'recebida' ? [] : [Sheets.buildChildSheetHTML(letter)];
    if (letter.status === 'respondida') parts.push(Sheets.buildReplySheetHTML(letter));
    else if (role === 'admin') parts.push(Sheets.buildReplySheetHTML(letter, { writing: true }));
    holder.innerHTML = parts.join('');
    holder.style.visibility = 'hidden';
    stage.appendChild(holder);
    holder.querySelectorAll('.sheet').forEach(Sheets.fitSheetText);
    return holder;
  }

  function slideFoldedLettersOut(env, holder) {
    const Sheets = window.EscolaLettersSheets, gsap = window.gsap, container = env.querySelector('.env-sheets'), envHeight = env.getBoundingClientRect().height;
    const wraps = [...holder.querySelectorAll('.sheet')].map((sheet, index) => {
      const wrap = Sheets.buildFoldWrap(sheet), timeline = Sheets.createUnfoldTimeline(gsap, wrap).pause();
      container.appendChild(wrap);
      gsap.set(wrap, { position: 'absolute', x: index * 10, y: 0 });
      return { wrap, timeline, sheet };
    });
    return play(gsap.timeline().to(wraps.map(item => item.wrap), { y: -(envHeight * 0.62), duration: 0.7, ease: 'power2.out', stagger: 0.12 })).then(() => wraps);
  }

  function moveWrapToStage(item, stage) {
    const rect = item.wrap.getBoundingClientRect(), stageRect = stage.getBoundingClientRect(), gsap = window.gsap;
    gsap.set(item.wrap, { clearProps: 'all' });
    Object.assign(item.wrap.style, { position: 'absolute', left: `${rect.left - stageRect.left}px`, top: `${rect.top - stageRect.top}px`, zIndex: 9 });
    stage.appendChild(item.wrap);
  }

  async function carryAndUnfold(items, env, stage) {
    const gsap = window.gsap;
    items.forEach(item => moveWrapToStage(item, stage));
    gsap.to(env, { yPercent: 55, opacity: 0, duration: 0.6, ease: 'power2.in', delay: 0.1 });
    window.EscolaApp.Sound.playWhoosh();
    await Promise.all(items.map((item, index) => {
      const from = item.wrap.getBoundingClientRect(), to = item.sheet.getBoundingClientRect();
      return play(gsap.to(item.wrap, { x: to.left - from.left, y: to.top - from.top, rotation: index ? 1.6 : -1.4, duration: 0.6, ease: 'power2.inOut', delay: index * 0.1 }));
    }));
    window.EscolaApp.Sound.playPaperRustle('reveal');
    await Promise.all(items.map((item, index) => play(item.timeline.delay(index * 0.12).play())));
    items.forEach(item => { item.wrap.remove(); item.sheet.style.visibility = 'visible'; });
  }

  function describeFinalHint(letter, role) {
    const name = window.EscolaSprites.getCharacterMeta(letter.toCharacterId || 'professora_emma').name;
    if (letter.direction === 'recebida') return `Uma carta de ${name} para você!`;
    if (letter.status === 'respondida') return role === 'admin' ? 'Sua resposta já foi enviada.' : `Pronto! Leia o que ${name} respondeu.`;
    return role === 'admin' ? 'Escreva a resposta, escolha o selo e segure para lacrar.' : `Sua carta está na mesa de ${name}. A resposta já vem!`;
  }

  async function open(letterId, slot) {
    if (busy || active) return;
    const letter = getLetters().find(item => item.id === letterId);
    if (!letter) return;
    busy = true;
    const role = window.EscolaLettersDesk.getRole(), Env = window.EscolaLettersEnvelope, gsap = window.gsap;
    const reader = buildReaderShell(), stage = byId('reader-stage');
    reader.hidden = false;
    stage.insertAdjacentHTML('beforeend', Env.buildEnvelopeHTML(letter, role));
    const env = stage.querySelector('.env'), info = Env.describeEnvelope(letter, role);
    active = { letter, slot, role };
    slot.style.visibility = 'hidden';
    window.EscolaApp.Sound.playPaperRustle('focus');
    gsap.fromTo(reader, { opacity: 0 }, { opacity: 1, duration: 0.25 });
    await flyEnvelopeToCenter(slot, env);
    await flipEnvelopeToBack(env);
    const seal = env.querySelector('.env-seal');
    seal.classList.add('seal-glow');
    setHint('Toque no selo de cera!');
    busy = false;
    await new Promise(resolve => { seal.addEventListener('click', resolve, { once: true }); seal.addEventListener('keydown', event => { if (event.key === 'Enter' || event.key === ' ') resolve(); }, { once: true }); });
    if (!active) return;
    busy = true;
    setHint('');
    await breakWaxSeal(env, stage, info.wax);
    await openEnvelopeFlap(env);
    const holder = buildRealSheets(letter, role);
    const items = await slideFoldedLettersOut(env, holder);
    await carryAndUnfold(items, env, stage);
    Env.markLetterSeen(letter.id);
    setHint(describeFinalHint(letter, role));
    window.EscolaLettersReply?.attach?.({ letter, role, stage, actions: byId('reader-actions') });
    busy = false;
  }

  function finishClose() {
    const reader = byId('mail-reader'), { slot, letter } = active, gsap = window.gsap;
    window.EscolaLettersReply?.detach?.();
    reader.hidden = true;
    reader.innerHTML = '';
    active = null;
    busy = false;
    window.EscolaLettersDesk.refreshAfterDataChange();
    const liveSlot = document.body.contains(slot) ? slot : document.querySelector(`.env-slot[data-letter-id="${letter.id}"]`);
    if (!liveSlot) return;
    liveSlot.style.visibility = 'visible';
    gsap.fromTo(liveSlot, { scale: 1.12 }, { scale: 1, duration: 0.4, ease: 'back.out(2)', clearProps: 'scale' });
  }

  function close() {
    if (!active || busy) return;
    busy = true;
    const gsap = window.gsap, reader = byId('mail-reader'), sheets = reader.querySelectorAll('.reader-sheets .sheet');
    window.EscolaApp.Sound.playSoftWhoosh();
    gsap.timeline({ onComplete: finishClose })
      .to(sheets, { y: 70, opacity: 0, scale: 0.92, duration: 0.3, ease: 'power2.in', stagger: 0.05 })
      .to(reader, { opacity: 0, duration: 0.25 }, '-=0.1');
  }

  document.addEventListener('keydown', event => { if (event.key === 'Escape') close(); });

  window.EscolaLettersReader = { open, close, isBusy: () => busy };
})();
