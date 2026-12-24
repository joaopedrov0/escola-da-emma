/**
 * Escola da Emma - Página Relatórios do app dos pais (window.EscolaReportsPage)
 * Lista dos mini-relatórios (os sem carimbo marcados) e o relatório escolhido inteiro: o texto que ela
 * escreveu no livro do jogo (títulos, parágrafos, desenhos, gravações e "acertou?", em `blocks`) ou, nos
 * relatórios antigos, hipótese, como testou, resultado, descoberta, desenho e voz; depois os carimbos da
 * família e o parecer da Professora Emma (editar o parecer reescreve a carta que ela recebe no correio).
 */
(function () {
  'use strict';

  const HYPOTHESIS_RESULT_LABELS = { sim: 'Sim, acertou', em_parte: 'Em parte', nao: 'Não, descobriu outra coisa' };
  const STAMP_LABELS = { brilhante: ['Raciocínio Brilhante!', '💡'], cientista: ['Cientista de Primeira!', '🔬'], incrivel: ['Explicação Incrível!', '🌟'], orgulho: ['Orgulho da Família!', '❤️'] };
  const byId = id => document.getElementById(id);
  const esc = value => window.EscolaApp.escapeHtml(value);
  let selectedReportId = null;

  function sortedReports() {
    return [...window.EscolaApp.State.reports].sort((a, b) => String(b.createdAt).localeCompare(String(a.createdAt)));
  }

  function renderReportsList(reports) {
    const { formatDate } = window.EscolaApp;
    byId('reports-list').innerHTML = reports.map(report => {
      const stamped = (report.stamps || []).length > 0;
      return `<li><button type="button" class="admin-list-button ${report.id === selectedReportId ? 'active' : ''}" data-report-id="${esc(report.id)}">
        <strong>${esc(report.icone || '')} ${esc(report.missionTitle || 'Descoberta')}</strong><span class="text-muted">${esc(formatDate(report.createdAt))}</span>
        ${stamped ? '' : '<span class="status-pill is-attention">Sem carimbo</span>'}</button></li>`;
    }).join('') || '<li class="admin-list-empty">Nenhum relatório ainda. Ela escreve na mesa da sala de escrita.</li>';
  }

  function buildFieldHTML(label, text) {
    return text ? `<div class="report-field"><h4>${esc(label)}</h4><p>${esc(text)}</p></div>` : '';
  }

  /** Um bloco do relatório escrito no jogo, na ordem em que ela escreveu. */
  function buildBlockHTML(block) {
    const { resolveMediaUrl } = window.EscolaApp;
    if (block.type === 'heading') return `<h4 class="report-block-heading">${esc(block.text)}</h4>`;
    if (block.type === 'text') return `<p class="report-block-text">${esc(block.text)}</p>`;
    if (block.type === 'result') return `<p class="report-block-text"><strong>A hipótese estava certa?</strong> ${esc(HYPOTHESIS_RESULT_LABELS[block.value] || '')}</p>`;
    if (block.type === 'image') return `<figure class="report-image"><img src="${esc(resolveMediaUrl(block.url))}" alt="Desenho do relatório"></figure>`;
    if (block.type === 'audio') return `<audio controls src="${esc(resolveMediaUrl(block.url))}"></audio>`;
    return '';
  }

  function buildReportBodyHTML(report) {
    if (Array.isArray(report.blocks) && report.blocks.length) {
      return `<div class="report-field report-blocks">${report.blocks.map(buildBlockHTML).join('')}</div>`;
    }
    return `${buildFieldHTML('Hipótese', report.hypothesis)}${buildFieldHTML('Como ela testou', report.howTested)}
      ${buildFieldHTML('A hipótese estava certa?', HYPOTHESIS_RESULT_LABELS[report.hypothesisResult])}${buildFieldHTML('O que ela descobriu', report.discoveryText)}
      ${buildMediaHTML(report)}`;
  }

  function buildMediaHTML(report) {
    const { resolveMediaUrl } = window.EscolaApp, image = resolveMediaUrl(report.imageUrl), audio = resolveMediaUrl(report.audioUrl);
    const imageHTML = image ? `<figure class="report-image"><img src="${esc(image)}" alt="Desenho do relatório"></figure>` : '';
    const audioHTML = audio ? `<div class="report-field"><h4>A voz dela</h4><audio controls src="${esc(audio)}"></audio></div>` : '';
    return imageHTML + audioHTML;
  }

  function buildStampsHTML(report) {
    const stamps = (report.stamps || []).map(stamp => `<li class="report-stamp" title="${esc(stamp.comment || '')}">${esc(stamp.stampIcon || '')} ${esc(stamp.stampLabel || '')}
      <span class="text-muted">${esc(stamp.author || 'Família')}${stamp.comment ? `: ${esc(stamp.comment)}` : ''}</span></li>`).join('');
    return `<div class="report-field"><h4>Carimbos da família</h4><ul class="report-stamps">${stamps || '<li class="text-muted">Nenhum carimbo ainda.</li>'}</ul>
      <button type="button" class="btn" data-open-stamp="${esc(report.id)}">Carimbar</button></div>`;
  }

  /** Saudação e despedida da carta que leva o parecer: as que já estão nela ou as do perfil da Emma. */
  function feedbackLetterFrame(report) {
    const { State } = window.EscolaApp, letter = (State.letters || []).find(item => item.reportId === report.id);
    const characterId = letter?.fromCharacterId || window.EscolaSprites.getMentorId();
    const profile = window.EscolaLettersCatalog.getCharacterLetterProfile(characterId);
    return window.EscolaLettersSheets.getReplyFrame(letter || { authorName: State.student?.name || 'Exploradora' }, profile);
  }

  function buildFeedbackHTML(report) {
    const feedback = report.emmaFeedback?.text || report.emmaFeedback || '', frame = feedbackLetterFrame(report);
    return `<div class="report-field"><h4>Parecer da Professora Emma</h4>
      <p class="text-muted">Ela lê este parecer na carta da Professora Emma que chega no correio. Editar aqui muda a carta também.</p>
      <label class="form-group">Saudação<input type="text" id="report-feedback-greeting" maxlength="120" value="${esc(frame.greeting)}"></label>
      <textarea id="report-feedback-input" rows="3" maxlength="520" aria-label="Parecer">${esc(feedback)}</textarea>
      <label class="form-group">Despedida e assinatura<textarea id="report-feedback-closing" rows="2" maxlength="200">${esc(frame.closing)}</textarea></label>
      <div class="admin-actions-row"><button type="button" class="btn btn-primary" data-save-feedback="${esc(report.id)}">Salvar parecer</button></div></div>`;
  }

  function buildReportDetailHTML(report) {
    const { formatDate } = window.EscolaApp;
    return `<header class="report-detail-header"><h3>${esc(report.icone || '')} ${esc(report.missionTitle || 'Descoberta')}</h3>
        <span class="text-muted">${esc(report.categoryNome || '')} · ${esc(formatDate(report.createdAt))}</span></header>
      ${buildReportBodyHTML(report)}${buildStampsHTML(report)}${buildFeedbackHTML(report)}`;
  }

  function renderReportsPage() {
    const reports = sortedReports();
    if (!reports.some(report => report.id === selectedReportId)) selectedReportId = reports[0]?.id || null;
    renderReportsList(reports);
    const report = reports.find(item => item.id === selectedReportId), detail = byId('report-detail');
    detail.hidden = !report;
    detail.innerHTML = report ? buildReportDetailHTML(report) : '';
  }

  function openStampModal(reportId) {
    byId('modal-stamp').dataset.reportId = reportId;
    byId('modal-stamp').classList.add('active');
  }

  async function applyStampToReport() {
    const { API, applySchoolState, showToast, renderUI } = window.EscolaApp, modal = byId('modal-stamp');
    const stampType = modal.querySelector('input[name="stamp_choice"]:checked')?.value || 'brilhante', [stampLabel, stampIcon] = STAMP_LABELS[stampType];
    const author = byId('stamp-input-author').value, comment = byId('stamp-input-comment').value.trim();
    try {
      const result = await API.addStamp(modal.dataset.reportId, { author, stampType, stampLabel, stampIcon, comment });
      if (result?.state) applySchoolState(result.state);
      modal.classList.remove('active');
      byId('stamp-input-comment').value = '';
      renderUI();
      showToast(`Carimbo de ${author} colocado. Ela vê na estante da casa.`);
    } catch (error) {
      showToast(error.message || 'Não foi possível salvar o carimbo.');
    }
  }

  async function saveEmmaFeedback(reportId) {
    const { API, applySchoolState, showToast, renderUI } = window.EscolaApp, text = byId('report-feedback-input').value.trim();
    if (!text) return showToast('Escreva o parecer antes de salvar.');
    try {
      const frame = { greetingText: byId('report-feedback-greeting').value.trim(), closingText: byId('report-feedback-closing').value.trim() };
      const result = await API.addEmmaFeedback(reportId, text, frame);
      if (result?.state) applySchoolState(result.state);
      renderUI();
      showToast('Parecer salvo. A carta da Professora Emma mudou junto.');
    } catch (error) {
      showToast(error.message || 'Não foi possível salvar o parecer.');
    }
  }

  function setupReportsPage() {
    byId('reports-list').addEventListener('click', event => {
      const button = event.target.closest('[data-report-id]');
      if (button) { selectedReportId = button.dataset.reportId; renderReportsPage(); }
    });
    byId('report-detail').addEventListener('click', event => {
      const stamp = event.target.closest('[data-open-stamp]'), save = event.target.closest('[data-save-feedback]');
      if (stamp) openStampModal(stamp.dataset.openStamp);
      else if (save) saveEmmaFeedback(save.dataset.saveFeedback);
    });
    byId('btn-confirm-stamp').addEventListener('click', applyStampToReport);
    byId('btn-cancel-stamp').addEventListener('click', () => byId('modal-stamp').classList.remove('active'));
  }

  window.EscolaReportsPage = { setupReportsPage, renderReportsPage };
})();
