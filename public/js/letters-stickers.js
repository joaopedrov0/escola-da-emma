/**
 * Escola da Emma - Adesivos da carta (window.EscolaLettersStickers)
 * Arte do adesivo (emblema com borda branca recortada), camada de adesivos colados na folha
 * e o painel de escolha. A posição de cada adesivo é guardada em % da folha: { id, x, y, rot }.
 */
(function () {
  'use strict';

  const esc = value => window.EscolaApp.escapeHtml(value);

  function buildStickerSVG(stickerId) {
    const sticker = window.EscolaLettersCatalog.STICKERS[stickerId];
    if (!sticker) return '';
    const Art = window.EscolaLettersArt;
    return `<svg viewBox="0 0 56 56" aria-hidden="true"><circle cx="28" cy="28" r="25.5" fill="#fffdf4" stroke="rgba(60,40,10,0.22)" stroke-width="1.4"/>
      <g transform="translate(9 9) scale(0.79)" color="${sticker.color}">${Art.EMBLEMS[sticker.emblem]}</g></svg>`;
  }

  function buildStickerLayerHTML(stickers) {
    const items = (Array.isArray(stickers) ? stickers : []).map((sticker, index) =>
      `<button type="button" class="letter-sticker" data-index="${index}" tabindex="-1" aria-label="Adesivo ${esc(sticker.id)}"
        style="left:${sticker.x}%;top:${sticker.y}%;--rot:${sticker.rot || 0}deg">${buildStickerSVG(sticker.id)}</button>`).join('');
    return `<div class="sheet-stickers">${items}</div>`;
  }

  function buildStickerPanelHTML({ armedId, placedCount, maxCount }) {
    const { STICKERS } = window.EscolaLettersCatalog, Unlocks = window.EscolaLettersUnlocks;
    const slots = Object.entries(STICKERS).map(([id, sticker]) => {
      const unlocked = Unlocks.isUnlocked(sticker.unlock);
      return `<button type="button" class="sticker-pick ${unlocked ? '' : 'is-locked'} ${id === armedId ? 'is-selected' : ''}" data-sticker="${id}"
        data-hint="${esc(Unlocks.describeUnlock(sticker.unlock))}" aria-label="${esc(sticker.label)}${unlocked ? '' : ' (bloqueado)'}" aria-pressed="${id === armedId}">
        <span class="sticker-art">${buildStickerSVG(id)}</span><b>${esc(sticker.label)}</b></button>`;
    }).join('');
    const status = armedId ? 'Toque na folha para colar o adesivo.' : 'Escolha um adesivo e toque na folha.';
    return `${slots}<div class="sticker-tools"><span class="panel-note">${status} (${placedCount}/${maxCount})</span>
      <button type="button" class="sticker-undo" id="sticker-undo" ${placedCount ? '' : 'disabled'}>Tirar o último</button></div>`;
  }

  window.EscolaLettersStickers = { buildStickerSVG, buildStickerLayerHTML, buildStickerPanelHTML };
})();
