/**
 * Escola da Emma - Envelopes do Correio (window.EscolaLettersEnvelope)
 * Frente (endereço, selo postal, carimbo) e verso (aba e selo de cera), e o registro de respostas já lidas.
 */

(function () {
  'use strict';

  const SEEN_STORAGE_KEY = 'escola_letters_seen';
  const MONTHS = ['JAN', 'FEV', 'MAR', 'ABR', 'MAI', 'JUN', 'JUL', 'AGO', 'SET', 'OUT', 'NOV', 'DEZ'];

  function readSeenLetterIds() {
    try { return JSON.parse(localStorage.getItem(SEEN_STORAGE_KEY) || '[]'); } catch (_) { return []; }
  }

  function markLetterSeen(letterId) {
    const seen = new Set(readSeenLetterIds());
    seen.add(letterId);
    try { localStorage.setItem(SEEN_STORAGE_KEY, JSON.stringify([...seen])); } catch (_) { /* sem armazenamento: só não lembra */ }
  }

  function isLetterSeen(letterId) {
    return readSeenLetterIds().includes(letterId);
  }

  function formatPostmarkDate(isoDate) {
    const date = new Date(isoDate);
    return Number.isNaN(date.getTime()) ? '' : `${date.getDate()} ${MONTHS[date.getMonth()]}`;
  }

  function buildEnvelopeFolds() {
    return `<svg class="env-folds" viewBox="0 0 100 69" preserveAspectRatio="none" aria-hidden="true" fill="none">
      <path d="M-1 0L50 40L101 0" stroke="rgba(35,18,5,.42)" stroke-width="3" vector-effect="non-scaling-stroke" style="filter:blur(1.2px)"/>
      <path d="M-1 0L50 40L101 0" stroke="rgba(70,40,14,.6)" stroke-width="1" vector-effect="non-scaling-stroke"/>
      <path d="M0 69L38 33M100 69L62 33" stroke="rgba(70,40,14,.32)" stroke-width="1" vector-effect="non-scaling-stroke"/>
      <path d="M0 68L37 32.4M100 68L63 32.4" stroke="rgba(255,240,210,.3)" stroke-width="1" vector-effect="non-scaling-stroke"/></svg>`;
  }

  function describeEnvelope(letter, role) {
    const Art = window.EscolaLettersArt, isReply = letter.status === 'respondida';
    const profile = window.EscolaLettersCatalog.getCharacterLetterProfile(letter.toCharacterId || 'professora_emma');
    if (isReply) {
      const tag = role === 'admin' ? { text: 'RESPONDIDA', cls: 'is-calm' } : isLetterSeen(letter.id) ? null : { text: 'NOVA!', cls: 'is-new' };
      return { isReply, cream: true, emblem: profile.sealEmblem, wax: profile.sealColor, ink: profile.sealColor, title: profile.signature, recipient: letter.authorName || 'Exploradora', date: letter.repliedAt, tag };
    }
    const stamp = Art.findStampById(letter.stampId);
    const tag = role === 'admin' ? { text: 'RESPONDER', cls: 'is-new' } : { text: 'AGUARDANDO', cls: 'is-calm' };
    return { isReply, cream: false, emblem: stamp.emblem, wax: stamp.wax, ink: stamp.ink, title: stamp.title, recipient: profile.addressName, date: letter.createdAt, tag };
  }

  function buildEnvelopeHTML(letter, role) {
    const Art = window.EscolaLettersArt, info = describeEnvelope(letter, role), esc = window.EscolaApp.escapeHtml;
    const tag = info.tag ? `<div class="env-tag ${info.tag.cls}">${info.tag.text}</div>` : '';
    return `<div class="env ${info.cream ? 'env-cream' : 'env-kraft'}" data-letter-id="${esc(letter.id)}">
      <div class="env-face env-face-front"><div class="env-paper"></div>${tag}
        <div class="env-postmark">${Art.buildPostmarkSVG({ date: formatPostmarkDate(info.date) })}</div>
        <div class="env-stamp">${Art.buildPostageStampSVG({ emblem: info.emblem, ink: info.ink, title: info.title })}</div>
        <div class="env-addr"><small>Para</small><b>${esc(info.recipient)}</b></div></div>
      <div class="env-face env-face-back"><div class="env-liner"></div><div class="env-sheets"></div>
        <div class="env-paper env-pocket"></div>${buildEnvelopeFolds()}
        <div class="env-flap"><div class="env-paper env-flap-out"></div><div class="env-paper env-liner env-flap-in"></div></div>
        <div class="env-seal" role="button" tabindex="0" aria-label="Quebrar o selo de cera">${Art.buildWaxSealSVG({ emblem: info.emblem, color: info.wax, seed: letter.id + 'w', size: 80 })}</div></div></div>`;
  }

  function computeTableTilt(letterId, index) {
    let hash = index * 7;
    for (const char of letterId) hash = (hash * 31 + char.charCodeAt(0)) % 997;
    return ((hash % 50) / 10 - 2.5).toFixed(1);
  }

  window.EscolaLettersEnvelope = { buildEnvelopeHTML, computeTableTilt, markLetterSeen, isLetterSeen, describeEnvelope };
})();
