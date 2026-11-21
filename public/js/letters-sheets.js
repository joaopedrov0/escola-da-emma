/**
 * Escola da Emma - Folhas de carta (window.EscolaLettersSheets)
 * Carta da Exploradora (caderno, estrelado, botânico, pergaminho), papel timbrado da Emma,
 * folha de escrita, encaixe do texto (sem rolagem) e dobra em três partes.
 */

(function () {
  'use strict';

  const MIN_LINE_SCALE = 0.62;
  const CHILD_TEXT_LIMIT = 420;
  const REPLY_TEXT_LIMIT = 520;

  function escapeText(value) {
    return window.EscolaApp.escapeHtml(value);
  }

  const isClosingLine = line => /^(com (carinho|admiração|amor|saudade)|um abraço|abraços|beijos)/i.test(line.trim());
  const isSignatureLine = line => /^(professora emma|profª emma|exploradora|emma)\.?$/i.test(line.trim());

  function cleanLetterText(value) {
    const lines = String(value || '').replace(/\p{Extended_Pictographic}|\uFE0F/gu, '').split('\n').map(line => line.trimEnd());
    while (lines.length && !lines[0].trim()) lines.shift();
    if (lines.length > 1 && /^querid[oa]\b[^\n]{0,40}[,!:]$/i.test(lines[0].trim())) lines.shift();
    while (lines.length && !lines[lines.length - 1].trim()) lines.pop();
    for (let pass = 0; pass < 2; pass++) {
      const last = lines[lines.length - 1];
      if (last !== undefined && (isSignatureLine(last) || isClosingLine(last))) lines.pop();
    }
    return lines.join('\n').trim();
  }

  function textToHtml(value) {
    return escapeText(cleanLetterText(value)).replace(/\n/g, '<br>');
  }

  function buildSealMarkup(stampId, seed) {
    const Art = window.EscolaLettersArt, stamp = Art.findStampById(stampId);
    return Art.buildWaxSealSVG({ emblem: stamp.emblem, color: stamp.wax, seed: seed || stamp.id, size: 64 });
  }

  function buildBotanicDecoration() {
    return `<svg class="sheet-deco" viewBox="0 0 100 100" aria-hidden="true"><g fill="none" stroke="#4d7a4f" stroke-width="1.4" stroke-linecap="round">
      <path d="M4 96C10 60 30 32 62 14"/><path d="M14 78c10-2 16-8 20-16M22 62c9 0 15-5 19-12M32 48c8 0 13-4 17-10M10 90c-2-9 2-17 9-22"/></g>
      <g fill="#6a9a62" opacity=".55"><path d="M34 62c8-1 14-6 16-13-8 0-14 5-16 13z"/><path d="M24 76c7-1 12-5 14-11-7 0-12 4-14 11z"/><path d="M44 46c7-1 12-5 14-11-7 0-12 4-14 11z"/></g></svg>`;
  }

  function getAddressedProfile(letter) {
    return window.EscolaLettersCatalog.getCharacterLetterProfile(letter.toCharacterId || 'professora_emma');
  }

  function buildWritingStyle(paper, inkId, fontId) {
    return window.EscolaLettersCatalog.buildWritingStyleAttribute({ paper, inkId, fontId });
  }

  function resolvePaperStyle(paperStyle) {
    return window.EscolaLettersCatalog.PAPERS[paperStyle] ? paperStyle : 'caderno';
  }

  function buildPaperClip(seed, style) {
    const isNotebook = style === 'caderno';
    return window.EscolaLettersArt.buildTornPolygon({ seed, edges: isNotebook ? ['left'] : ['left', 'right', 'top', 'bottom'], jag: isNotebook ? 0.45 : 0.7 });
  }

  function buildChildSheetHTML(letter) {
    const style = resolvePaperStyle(letter.paperStyle), profile = getAddressedProfile(letter);
    return `<div class="sheet sheet-child paper-${style}" data-paper="${style}" style="${buildWritingStyle(style, letter.inkId, letter.fontId)}">
      <div class="sheet-paper" style="clip-path:${buildPaperClip(letter.id || 'carta', style)}"></div>${style === 'botanico' ? buildBotanicDecoration() : ''}
      <div class="sheet-content">
        <div class="sheet-date">${escapeText(window.EscolaApp.formatDate(letter.createdAt))}</div>
        <div class="sheet-greeting">${escapeText(profile.greetingTo)}</div>
        <div class="sheet-subject">${escapeText(letter.subject || '')}</div>
        <div class="sheet-text">${textToHtml(letter.bodyText || '')}</div>
        <div class="sheet-sign">Com carinho, <b>${escapeText(letter.authorName || 'Exploradora')}</b></div>
      </div>
      ${window.EscolaLettersStickers.buildStickerLayerHTML(letter.stickers)}
      <div class="sheet-seal-slot">${buildSealMarkup(letter.stampId, letter.id)}</div></div>`;
  }

  function buildCrest(profile) {
    const Art = window.EscolaLettersArt;
    return `<svg class="sheet-crest" viewBox="0 0 48 48" aria-hidden="true"><g color="${profile.sealColor}">${Art.EMBLEMS[profile.crestEmblem]}</g></svg>`;
  }

  function buildReplySheetHTML(letter, { writing = false } = {}) {
    const Art = window.EscolaLettersArt, Catalog = window.EscolaLettersCatalog, profile = getAddressedProfile(letter);
    const meta = window.EscolaSprites.getCharacterMeta(letter.toCharacterId || 'professora_emma');
    const body = writing
      ? `<textarea class="sheet-text sheet-input" id="reply-body" maxlength="${REPLY_TEXT_LIMIT}" placeholder="Escreva a resposta de ${escapeText(meta.name)}..." aria-label="Resposta de ${escapeText(meta.name)}">${escapeText(letter.replyText || '')}</textarea>`
      : `<div class="sheet-text">${textToHtml(letter.replyText || '')}</div>`;
    return `<div class="sheet sheet-reply" data-paper="timbrado" style="${buildWritingStyle('pergaminho', profile.inkId, profile.fontId)}">
      <div class="sheet-paper" style="clip-path:${Art.buildTornPolygon({ seed: 'resp-' + (letter.id || 'nova'), edges: ['left', 'right', 'top', 'bottom'], jag: 0.55 })}"></div><div class="sheet-frame"></div><div class="sheet-watermark">${buildCrest(profile)}</div>
      <div class="sheet-content">
        <div class="sheet-letterhead">${buildCrest(profile)}<div><strong>${escapeText(meta.name)}</strong><span>${escapeText(profile.tagline)}</span></div></div>
        <div class="sheet-greeting">${escapeText(Catalog.fillGreeting(profile.replyGreeting, letter.authorName || 'Exploradora'))}</div>
        ${body}
        <div class="sheet-sign">${escapeText(profile.closing)}<br><b>${escapeText(profile.signature)}</b></div>
      </div>
      <div class="sheet-seal-slot sheet-seal-reply">${Art.buildWaxSealSVG({ emblem: profile.sealEmblem, color: profile.sealColor, seed: letter.id || 'resp', size: 64 })}</div></div>`;
  }

  function buildComposerSheetHTML({ paper, inkId, fontId, toCharacterId, stickers }) {
    const style = resolvePaperStyle(paper), profile = window.EscolaLettersCatalog.getCharacterLetterProfile(toCharacterId || 'professora_emma');
    return `<div class="sheet sheet-child sheet-composer paper-${style}" data-paper="${style}" style="${buildWritingStyle(style, inkId, fontId)}">
      <div class="sheet-paper" style="clip-path:${buildPaperClip('novo-' + style, style)}"></div>${style === 'botanico' ? buildBotanicDecoration() : ''}
      <div class="sheet-content">
        <div class="sheet-greeting">${escapeText(profile.greetingTo)}</div>
        <input class="sheet-subject sheet-input" id="compose-subject" maxlength="60" placeholder="Assunto da carta" aria-label="Assunto da carta">
        <textarea class="sheet-text sheet-input" id="compose-body" maxlength="${CHILD_TEXT_LIMIT}" placeholder="Escreva aqui..." aria-label="Texto da carta" required></textarea>
        <div class="sheet-sign" id="compose-sign"></div>
      </div>${window.EscolaLettersStickers.buildStickerLayerHTML(stickers)}</div>`;
  }

  function fitSheetText(sheet) {
    const text = sheet.querySelector('.sheet-text:not(.sheet-input)');
    if (!text) return;
    let scale = 1;
    sheet.style.setProperty('--line-scale', '1');
    while (text.scrollHeight > text.clientHeight + 1 && scale > MIN_LINE_SCALE) {
      scale -= 0.03;
      sheet.style.setProperty('--line-scale', scale.toFixed(2));
    }
  }

  function buildFoldPanel(sheet, index) {
    const clone = sheet.cloneNode(true);
    clone.removeAttribute('id');
    const back = index === 1 ? '' : '<div class="fold-back"></div>';
    return `<div class="fold-panel fold-${['top', 'mid', 'bot'][index]}"><div class="fold-front"><div class="fold-clone" style="--i:${index}">${clone.outerHTML}</div><div class="fold-shade"></div></div>${back}</div>`;
  }

  function buildFoldWrap(sheet) {
    const wrap = document.createElement('div');
    wrap.className = 'fold-wrap';
    wrap.innerHTML = [0, 1, 2].map(index => buildFoldPanel(sheet, index)).join('');
    return wrap;
  }

  function createUnfoldTimeline(gsap, wrap) {
    const top = wrap.querySelector('.fold-top'), bottom = wrap.querySelector('.fold-bot'), shades = wrap.querySelectorAll('.fold-shade');
    return gsap.timeline()
      .fromTo(top, { rotationX: -180 }, { rotationX: 0, duration: 0.6, ease: 'power2.inOut' })
      .fromTo(bottom, { rotationX: 180 }, { rotationX: 0, duration: 0.6, ease: 'power2.inOut' }, '-=0.25')
      .fromTo(shades, { opacity: 0.55 }, { opacity: 0, duration: 0.7, ease: 'power1.out' }, 0);
  }

  function createFoldTimeline(gsap, wrap) {
    const timeline = createUnfoldTimeline(gsap, wrap).pause().progress(1);
    return timeline.timeScale(1.25).reverse();
  }

  window.EscolaLettersSheets = {
    cleanLetterText, CHILD_TEXT_LIMIT, REPLY_TEXT_LIMIT,
    buildChildSheetHTML, buildReplySheetHTML, buildComposerSheetHTML, fitSheetText, buildFoldWrap, createUnfoldTimeline, createFoldTimeline
  };
})();
