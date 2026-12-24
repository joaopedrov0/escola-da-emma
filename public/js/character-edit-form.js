/**
 * Escola da Emma - Formulário da tela Editar personagem (window.EscolaCharacterEditForm)
 * Só o HTML: quem é (imagem, nome, papel, cor), o papel de carta (desenhos, tinta e letra escolhidos por
 * botão), as frases que já vêm escritas nas respostas e o fim (tirar da escola). O estado, os cliques e o
 * salvar ficam em window.EscolaCharacterEditPage.
 */
(function () {
  'use strict';

  const EMBLEM_LABELS = {
    lupa: 'Lupa', carta: 'Carta', estrela: 'Estrela', tomate: 'Tomate', foguete: 'Foguete', folha: 'Folha', microscopio: 'Microscópio',
    coroa: 'Coroa', coruja: 'Coruja', atomo: 'Átomo', pizza: 'Pizza', coracao: 'Coração', cadeado: 'Cadeado'
  };
  const esc = value => window.EscolaApp.escapeHtml(value);

  function buildTextFieldHTML(label, field, value, placeholder = '') {
    return `<label class="form-group">${label}<input type="text" data-field="${field}" maxlength="80" value="${esc(value)}" placeholder="${esc(placeholder)}"></label>`;
  }

  function buildColorFieldHTML(label, field, value) {
    return `<label class="form-group character-color-field">${label}<input type="color" data-field="${field}" value="${esc(value)}"></label>`;
  }

  /** Um grupo de botões em que só um fica marcado; o escolhido vai para `letter.<key>` do rascunho. */
  function buildChoiceGroupHTML(legend, key, options, selected) {
    const buttons = options.map(({ value, label, content, className, style }) => `<button type="button" class="character-choice ${className}" data-choice-key="${key}" data-choice-value="${esc(value)}"
      aria-pressed="${value === selected}" title="${esc(label)}" aria-label="${esc(label)}" ${style ? `style="${esc(style)}"` : ''}>${content}</button>`).join('');
    return `<fieldset class="character-choices"><legend>${legend}</legend><div class="character-choices-row">${buttons}</div></fieldset>`;
  }

  function buildEmblemChoicesHTML(legend, key, selected) {
    const options = Object.entries(window.EscolaLettersArt.EMBLEMS).map(([value, drawing]) => (
      { value, label: EMBLEM_LABELS[value] || value, className: 'is-emblem', content: `<svg viewBox="0 0 48 48" aria-hidden="true">${drawing}</svg>` }));
    return buildChoiceGroupHTML(legend, key, options, selected);
  }

  function buildInkChoicesHTML(selected) {
    const options = Object.entries(window.EscolaLettersCatalog.INKS).map(([value, ink]) => (
      { value, label: ink.label, className: 'is-ink', style: `--ink-color:${ink.color}`, content: '<span></span>' }));
    return buildChoiceGroupHTML('Tinta', 'inkId', options, selected);
  }

  function buildFontChoicesHTML(selected) {
    const options = Object.entries(window.EscolaLettersCatalog.FONTS).map(([value, font]) => (
      { value, label: font.label, className: 'is-font', style: `font-family:${font.family};font-size:${17 * font.scale}px`, content: esc(font.label) }));
    return buildChoiceGroupHTML('Letra', 'fontId', options, selected);
  }

  function buildIdentitySectionHTML(draft) {
    return `<section class="admin-card"><h3>Quem é</h3>
      <div class="character-identity">
        <div class="character-identity-picture"><span class="character-portrait is-large" id="character-edit-portrait"></span>
          <button type="button" class="btn" id="btn-character-picture"></button>
          <button type="button" class="btn btn-quiet" id="btn-character-picture-back"></button>
          <input type="file" id="character-picture-file" accept="image/png,image/jpeg,image/webp" hidden></div>
        <div class="character-identity-fields">${buildTextFieldHTML('Nome', 'name', draft.name, 'Ex: Dona Lúcia')}
          ${buildTextFieldHTML('Papel na escola', 'role', draft.role, 'Bibliotecária, vizinho, mascote')}
          ${buildColorFieldHTML('Cor do personagem', 'color', draft.color)}</div></div>
      <p class="text-muted" id="character-picture-note"></p></section>`;
  }

  function buildPaperSectionHTML(letter) {
    return `<section class="admin-card"><div><h3>O papel de carta</h3><p class="text-muted">A folha muda enquanto você escolhe.</p></div>
      <div class="character-field-pair">${buildTextFieldHTML('Nome na caixa de cartas dela', 'letter.addressName', letter.addressName)}${buildTextFieldHTML('Frase embaixo do nome', 'letter.tagline', letter.tagline)}</div>
      ${buildEmblemChoicesHTML('Desenho no alto da folha', 'crestEmblem', letter.crestEmblem)}
      ${buildEmblemChoicesHTML('Desenho do selo de cera', 'sealEmblem', letter.sealEmblem)}
      <div class="character-seal-and-ink">${buildColorFieldHTML('Cor do selo', 'letter.sealColor', letter.sealColor)}${buildInkChoicesHTML(letter.inkId)}</div>
      ${buildFontChoicesHTML(letter.fontId)}</section>`;
  }

  function buildPhrasesSectionHTML(letter) {
    return `<section class="admin-card"><div><h3>Frases prontas da resposta</h3><p class="text-muted">Já vêm escritas em cada resposta, e você pode mudar em cada carta. <strong>{nome}</strong> vira o nome dela.</p></div>
      <div class="character-phrases">${buildTextFieldHTML('Saudação', 'letter.replyGreeting', letter.replyGreeting)}${buildTextFieldHTML('Despedida', 'letter.closing', letter.closing)}
        ${buildTextFieldHTML('Assinatura', 'letter.signature', letter.signature)}</div></section>`;
  }

  function buildLeaveSectionHTML(draft) {
    if (!draft.id) return '';
    if (window.EscolaSprites.isCanonicalCharacter(draft.id)) {
      return '<p class="admin-notice">Este personagem tem um lugar no jogo e fica sempre na escola. A imagem e as cartas podem mudar.</p>';
    }
    return `<section class="admin-card character-leave"><div><h3>Tirar da escola</h3><p class="text-muted">Some do correio e das missões novas. Você pode trazer de volta quando quiser.</p></div>
      <button type="button" class="btn btn-danger" id="btn-character-leave">Tirar da escola</button></section>`;
  }

  function buildEditPageHTML(draft, title) {
    return `<header class="character-edit-header"><div><a class="character-edit-back" href="#/personagens">‹ Todos os personagens</a><h2>${esc(title)}</h2></div>
        <span class="character-edit-status" id="character-edit-status" role="status"></span>
        <button type="button" class="btn" id="btn-character-cancel">Cancelar</button>
        <button type="button" class="btn btn-primary" id="btn-character-save">${draft.id ? 'Salvar' : 'Criar personagem'}</button></header>
      <div class="character-edit-columns"><div class="character-edit-form" id="character-edit-form">
          ${buildIdentitySectionHTML(draft)}${buildPaperSectionHTML(draft.letter)}${buildPhrasesSectionHTML(draft.letter)}${buildLeaveSectionHTML(draft)}</div>
        <aside class="character-edit-preview"><h3>Como fica a carta</h3><div id="character-letter-preview"></div></aside></div>`;
  }

  window.EscolaCharacterEditForm = { buildEditPageHTML };
})();
