/**
 * Escola da Emma - Páginas do livro de descobertas
 * Monta as duas páginas de uma descoberta (esquerda: texto; direita: imagem, carimbos e parecer),
 * ajusta o texto à página sem rolagem e liga as ações (carimbo, parecer, imprimir).
 * Exposição global: window.EscolaBookPages
 */
(function () {
  'use strict';

  const MIN_PAGE_SCALE = 0.6;
  const SCALE_STEP = 0.05;
  const QUICK_STAMPS = [
    ['brilhante', 'Brilhante!'], ['cientista', 'Cientista!'], ['incrivel', 'Incrível!'], ['orgulho', 'Orgulho!']
  ];

  function buildReportAudioHTML(report) {
    const audioSrc = window.EscolaApp.resolveMediaUrl(report.audioUrl) || report.audioDataUrl;
    if (!audioSrc) return '';
    return `<div class="page-audio"><strong>Áudio da pequena cientista</strong><audio controls src="${audioSrc}"></audio></div>`;
  }

  function buildReportImageHTML(report) {
    const imageSrc = window.EscolaApp.resolveMediaUrl(report.imageUrl) || report.imageDataUrl;
    if (!imageSrc) return '<div class="report-no-illustration">Sem ilustração anexada</div>';
    return `<div class="report-illustration-frame"><img src="${imageSrc}" alt="Ilustração ou foto da descoberta"></div>`;
  }

  function buildStampChipsHTML(report) {
    const { escapeHtml } = window.EscolaApp;
    const stamps = Array.isArray(report.stamps) ? report.stamps : [];
    if (!stamps.length) return '<span class="stamps-empty">Nenhum carimbo ainda.</span>';
    return stamps.map(stamp => `
      <div class="stamp-badge-item" title="${escapeHtml(stamp.comment || '')}">
        <span class="stamp-icon">${stamp.stampIcon || ''}</span><span class="stamp-label">${escapeHtml(stamp.stampLabel || 'Parabéns!')}</span><span class="stamp-author">${escapeHtml(stamp.author || 'Família')}</span>
      </div>`).join('');
  }

  function buildStampActionsHTML(report) {
    const { escapeHtml } = window.EscolaApp;
    const role = window.EscolaAuthSession?.getActiveRole?.() || 'pesquisadora';
    if (role !== 'pais' && role !== 'admin') return '<span class="stamp-readonly-hint">Carimbos recebidos da sua família</span>';
    const buttons = QUICK_STAMPS.map(([type, label]) =>
      `<button type="button" class="btn-quick-stamp" data-report-id="${escapeHtml(report.id)}" data-stamp="${type}">${label}</button>`).join('');
    return `<div class="quick-stamp-buttons">${buttons}</div>`;
  }

  function buildFeedbackEditorHTML(report, feedbackText) {
    const { escapeHtml } = window.EscolaApp;
    if ((window.EscolaAuthSession?.getActiveRole?.() || 'pesquisadora') !== 'admin') return '';
    return `<button type="button" class="btn-edit-emma-feedback">Editar parecer</button>
      <div class="emma-feedback-editor" hidden><textarea rows="2" class="emma-feedback-input">${escapeHtml(feedbackText)}</textarea>
      <button type="button" class="btn-save-emma-feedback" data-report-id="${escapeHtml(report.id)}">Salvar parecer</button></div>`;
  }

  const HYPOTHESIS_RESULT_LABELS = { sim: 'Sim, acertei!', em_parte: 'Em parte', nao: 'Não, descobri outra coisa' };

  function buildMethodBoxesHTML(report) {
    const { escapeHtml } = window.EscolaApp;
    const tested = report.howTested
      ? `<div class="report-hypothesis-box"><span class="label">Como eu testei</span><p>${escapeHtml(report.howTested)}</p></div>` : '';
    const result = HYPOTHESIS_RESULT_LABELS[report.hypothesisResult];
    const verdict = result
      ? `<div class="report-hypothesis-box"><span class="label">Minha hipótese estava certa?</span><p>${escapeHtml(result)}</p></div>` : '';
    return tested + verdict;
  }

  function buildLeftPageInner(report) {
    const { State, escapeHtml, formatDate } = window.EscolaApp;
    const title = report.missionTitle || report.titulo || 'Descoberta científica';
    const author = report.author || State.student.name || 'Emma';
    const when = formatDate(report.createdAt || report.data);
    const discovery = report.discoveryText || report.descoberta || '';
    const hypothesis = report.hypothesis
      ? `<div class="report-hypothesis-box"><span class="label">Minha hipótese inicial</span><p>"${escapeHtml(report.hypothesis)}"</p></div>` : '';
    return `<header class="page-heading"><h3>${escapeHtml(title)}</h3>
        <span class="page-meta">Publicado por <strong>${escapeHtml(author)}</strong> em ${escapeHtml(when)}</span></header>
      ${hypothesis}
      ${buildMethodBoxesHTML(report)}
      <div class="report-discovery-box"><span class="label">O que eu descobri</span><p>${escapeHtml(discovery)}</p></div>
      ${buildReportAudioHTML(report)}`;
  }

  function buildRightPageInner(report) {
    const { Sprites, escapeHtml } = window.EscolaApp;
    const feedback = report.emmaFeedback?.text || report.emmaFeedback || 'Excelente observação científica!';
    return `${buildReportImageHTML(report)}
      <div class="stamps-section"><div class="stamps-header"><h5>Carimbos da família</h5>${buildStampActionsHTML(report)}</div>
        <div class="stamps-chips-list">${buildStampChipsHTML(report)}</div></div>
      <div class="emma-feedback-card">
        <div class="emma-feedback-avatar">${Sprites.getCharacterSVG('professora_emma', 'alegre')}</div>
        <div class="emma-feedback-content"><h5>Professora Emma diz</h5><p>"${escapeHtml(feedback)}"</p>${buildFeedbackEditorHTML(report, feedback)}</div>
      </div>`;
  }

  function wrapPage(innerHTML, side, pageNumber) {
    return `<div class="book-page page-${side}"><div class="page-inner">${innerHTML}</div><span class="page-number">${pageNumber}</span></div>`;
  }

  function buildSpread(report, spreadIndex) {
    return {
      left: wrapPage(buildLeftPageInner(report), 'left', spreadIndex * 2 + 1),
      right: wrapPage(buildRightPageInner(report), 'right', spreadIndex * 2 + 2)
    };
  }

  function fitPageContent(pageEl) {
    const inner = pageEl?.querySelector('.page-inner');
    if (!inner) return;
    let scale = 1;
    pageEl.style.setProperty('--page-scale', scale);
    while (inner.scrollHeight > inner.clientHeight + 1 && scale > MIN_PAGE_SCALE) {
      scale = Math.round((scale - SCALE_STEP) * 100) / 100;
      pageEl.style.setProperty('--page-scale', scale);
    }
  }

  function bindFeedbackActions(root, onFeedbackSaved) {
    const { State, API, Sound, showToast } = window.EscolaApp;
    root.querySelectorAll('.btn-edit-emma-feedback').forEach(button => {
      button.addEventListener('click', () => {
        const editor = button.parentElement.querySelector('.emma-feedback-editor');
        if (editor) editor.hidden = !editor.hidden;
      });
    });
    root.querySelectorAll('.btn-save-emma-feedback').forEach(button => {
      button.addEventListener('click', async () => {
        const text = button.parentElement.querySelector('.emma-feedback-input')?.value?.trim();
        if (!text) return;
        const result = await API.addEmmaFeedback(button.getAttribute('data-report-id'), text);
        if (result?.state?.reports) State.reports = result.state.reports;
        Sound.playChoice();
        showToast('Parecer da Professora Emma atualizado!');
        onFeedbackSaved();
      });
    });
  }

  function bindPageActions(root, onFeedbackSaved) {
    root.querySelectorAll('.btn-quick-stamp').forEach(button => {
      button.addEventListener('click', event => {
        event.stopPropagation();
        window.EscolaEncyclopediaStage?.openStampModal?.(button.getAttribute('data-report-id'), button.getAttribute('data-stamp'));
      });
    });
    bindFeedbackActions(root, onFeedbackSaved);
  }

  window.EscolaBookPages = { buildSpread, fitPageContent, bindPageActions };
})();
