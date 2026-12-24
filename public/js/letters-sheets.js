/**
 * Escola da Emma - Folhas de carta (window.EscolaLettersSheets)
 * Carta da Exploradora (caderno, estrelado, botânico, pergaminho), papel timbrado da Emma,
 * folha de escrita, encaixe do texto (sem rolagem) e dobra em três partes.
 * Carta dela com `freeForm`: ela mesma escreveu a saudação, a despedida e o nome, e a folha mostra o
 * texto como está. Resposta com `greetingText`/`closingText`: a saudação e a despedida que os pais
 * escreveram nela. Sem esses campos (as cartas de antes), a folha põe as do perfil do personagem.
 */

(function () {
  'use strict';

  const MIN_LINE_SCALE = 0.62;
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

  function rawTextToHtml(value) {
    return escapeText(String(value || '').trim()).replace(/\n/g, '<br>');
  }

  /** Saudação e despedida (com a assinatura na última linha) de uma resposta: as da carta ou as do perfil. */
  function getReplyFrame(letter, profile) {
    const name = letter.authorName || 'Exploradora';
    return {
      greeting: 'greetingText' in letter ? letter.greetingText : window.EscolaLettersCatalog.fillGreeting(profile.replyGreeting, name),
      closing: 'closingText' in letter ? letter.closingText : `${profile.closing}\n${profile.signature}`,
      framed: 'greetingText' in letter || 'closingText' in letter
    };
  }

  function closingToHtml(closing) {
    const lines = String(closing || '').split('\n').map(escapeText);
    return lines.map((line, index) => (index === lines.length - 1 && lines.length > 1 ? `<b>${line}</b>` : line)).join('<br>');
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
        ${letter.freeForm ? '' : `<div class="sheet-greeting">${escapeText(profile.greetingTo)}</div>`}
        <div class="sheet-subject">${escapeText(letter.subject || '')}</div>
        <div class="sheet-text">${letter.freeForm ? rawTextToHtml(letter.bodyText) : textToHtml(letter.bodyText || '')}</div>
        ${letter.freeForm ? '' : `<div class="sheet-sign">Com carinho, <b>${escapeText(letter.authorName || 'Exploradora')}</b></div>`}
      </div>
      ${window.EscolaLettersStickers.buildStickerLayerHTML(letter.stickers)}
      <div class="sheet-seal-slot">${buildSealMarkup(letter.stampId, letter.id)}</div></div>`;
  }

  function buildCrest(profile) {
    const Art = window.EscolaLettersArt;
    return `<svg class="sheet-crest" viewBox="0 0 48 48" aria-hidden="true"><g color="${profile.sealColor}">${Art.EMBLEMS[profile.crestEmblem]}</g></svg>`;
  }

  function buildReplySheetHTML(letter, { writing = false } = {}) {
    const Art = window.EscolaLettersArt, profile = getAddressedProfile(letter), frame = getReplyFrame(letter, profile);
    const meta = window.EscolaSprites.getCharacterMeta(letter.toCharacterId || 'professora_emma');
    const body = writing
      ? `<textarea class="sheet-text sheet-input" id="reply-body" maxlength="${REPLY_TEXT_LIMIT}" placeholder="Escreva a resposta de ${escapeText(meta.name)}..." aria-label="Resposta de ${escapeText(meta.name)}">${escapeText(letter.replyText || '')}</textarea>`
      : `<div class="sheet-text">${frame.framed ? rawTextToHtml(letter.replyText) : textToHtml(letter.replyText || '')}</div>`;
    const greeting = writing
      ? `<input type="text" class="sheet-greeting sheet-input" id="reply-greeting" maxlength="120" value="${escapeText(frame.greeting)}" aria-label="Saudação">`
      : `<div class="sheet-greeting">${escapeText(frame.greeting)}</div>`;
    const closing = writing
      ? `<textarea class="sheet-sign sheet-input" id="reply-closing" rows="2" maxlength="200" aria-label="Despedida e assinatura">${escapeText(frame.closing)}</textarea>`
      : `<div class="sheet-sign">${closingToHtml(frame.closing)}</div>`;
    return `<div class="sheet sheet-reply" data-paper="timbrado" style="${buildWritingStyle('pergaminho', profile.inkId, profile.fontId)}">
      <div class="sheet-paper" style="clip-path:${Art.buildTornPolygon({ seed: 'resp-' + (letter.id || 'nova'), edges: ['left', 'right', 'top', 'bottom'], jag: 0.55 })}"></div><div class="sheet-frame"></div><div class="sheet-watermark">${buildCrest(profile)}</div>
      <div class="sheet-content">
        <div class="sheet-letterhead">${buildCrest(profile)}<div><strong>${escapeText(meta.name)}</strong><span>${escapeText(profile.tagline)}</span></div></div>
        ${greeting}
        ${body}
        ${closing}
      </div>
      <div class="sheet-seal-slot sheet-seal-reply">${Art.buildWaxSealSVG({ emblem: profile.sealEmblem, color: profile.sealColor, seed: letter.id || 'resp', size: 64 })}</div></div>`;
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

  window.EscolaLettersSheets = {
    REPLY_TEXT_LIMIT, buildChildSheetHTML, buildReplySheetHTML, fitSheetText, getReplyFrame
  };
})();
