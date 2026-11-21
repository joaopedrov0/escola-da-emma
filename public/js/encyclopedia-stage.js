/**
 * ============================================================================
 * ESCOLA DA EMMA - GRANDE ENCICLOPÉDIA & BASTIDORES (encyclopedia-stage.js)
 * Mural Paginado, Descobertas Modo Livro, Carimbos, Medalhas e Mentoria
 * ============================================================================
 */

(function () {
  'use strict';

  function renderBadgesGallery() {
    const { State, escapeHtml } = window.EscolaApp;
    const container = document.getElementById('badges-container');
    if (!container) return;
    container.innerHTML = State.badges.map((badge) => `
      <div class="badge-medal-card ${badge.unlocked ? 'unlocked' : 'locked'}">
        <div class="badge-icon-wrap">${badge.icon || '🏅'}</div>
        <h4>${escapeHtml(badge.title || 'Conquista')}</h4>
        <p>${escapeHtml(badge.description || '')}</p>
        ${badge.unlocked ? '<span class="badge-unlock-date">✨ Desbloqueada!</span>' : '<span style="font-size:13px; color:#94a3b8; font-weight:700;">🔒 Bloqueada</span>'}
      </div>`).join('');
  }

  function renderParentsBackstage() {
    if (window.EscolaCorkboardStage?.renderCorkboardNotes) return window.EscolaCorkboardStage.renderCorkboardNotes();
    const { State, escapeHtml, formatDate } = window.EscolaApp;
    const list = document.getElementById('parents-questions-list');
    if (!list) return;

    if (!State.questions.length) {
      list.innerHTML = '<div style="padding:16px; text-align:center; color:#94a3b8;">Nenhuma pergunta enviada ainda pela caixinha.</div>';
      return;
    }

    const sortedQuestions = [...State.questions].reverse();
    list.innerHTML = sortedQuestions.map((q) => `
      <div class="question-mentor-item">
        <div>
          <p>"${escapeHtml(q.questionText || q.texto || '')}"</p>
          <span style="font-size:12px; color:#94a3b8;">${formatDate(q.createdAt)}</span>
        </div>
        <button class="btn-convert-mission" data-question="${escapeHtml(q.questionText || q.texto || '')}" type="button">✨ Transformar em Missão</button>
      </div>
    `).join('');

    list.querySelectorAll('.btn-convert-mission').forEach((btn) => {
      btn.addEventListener('click', () => {
        const qText = btn.getAttribute('data-question');
        const { navigateTo, showToast } = window.EscolaApp;
        navigateTo('#/pais/creator');
        const titleInput = document.getElementById('new-mission-title');
        if (titleInput) {
          titleInput.value = qText;
          titleInput.focus();
          generateModelDialog();
          showToast('Pergunta copiada para o criador de missões! ✨');
        }
      });
    });
  }

  function openStampModal(reportId, defaultStampType) {
    const { State } = window.EscolaApp;
    State.stampingReportId = reportId;
    const modal = document.getElementById('modal-stamp');
    if (!modal) return;
    if (defaultStampType) {
      const radio = modal.querySelector(`input[name="stamp_choice"][value="${defaultStampType}"]`);
      if (radio) radio.checked = true;
    }
    modal.classList.add('active');
  }

  async function applyStampToReport() {
    const { State, API, Sound, showToast } = window.EscolaApp;
    const reportId = State.stampingReportId;
    if (!reportId) return;

    const author = document.getElementById('stamp-input-author')?.value || 'Família';
    const commentInput = document.getElementById('stamp-input-comment');
    const comment = commentInput?.value?.trim() || '';
    const stampType = document.querySelector('#modal-stamp input[name="stamp_choice"]:checked')?.value || 'brilhante';
    const stampLabels = { brilhante: ['Raciocínio Brilhante!', '💡'], cientista: ['Cientista de Primeira!', '🔬'], incrivel: ['Explicação Incrível!', '🌟'], orgulho: ['Orgulho da Família!', '❤️'] };
    const chosen = stampLabels[stampType] || stampLabels.brilhante;
    const payload = { author, stampType, stampLabel: chosen[0], stampIcon: chosen[1], comment };

    try {
      Sound.playStamp();
      const res = await API.addStamp(reportId, payload);
      if (res?.state?.reports) State.reports = res.state.reports;
      document.getElementById('modal-stamp')?.classList.remove('active');
      if (commentInput) commentInput.value = '';
      showToast(`Carimbo colocado com sucesso por ${author}! 💌`);
      window.EscolaBookshelf?.render?.();
    } catch (err) {
      console.error('Erro ao adicionar carimbo:', err);
      showToast('⚠️ Não foi possível salvar o carimbo.');
    }
  }

  async function submitQuestionFromBox(e) {
    e.preventDefault();
    const { State, API, Sound, showToast } = window.EscolaApp;
    const input = document.getElementById('input-question-text');
    const text = input?.value?.trim();
    if (!text) return;

    try {
      Sound.playClick();
      const res = await API.createQuestion(text);
      if (res?.state?.questions) State.questions = res.state.questions;
      if (input) input.value = '';
      showToast('📬 Pergunta entregue na caixinha da Professora Emma!');
      renderParentsBackstage();
    } catch (err) {
      console.error('Erro ao enviar pergunta:', err);
      showToast('⚠️ Erro ao enviar pergunta. Tente novamente.');
    }
  }

  function generateModelDialog() {
    const { Sprites, Sound } = window.EscolaApp;
    const title = document.getElementById('new-mission-title')?.value.trim() || 'Por que a Lua muda de formato?';
    const partner = document.getElementById('new-mission-partner')?.value || window.EscolaApp.Sprites.getDefaultPartnerId();
    const partnerMeta = Sprites.getCharacterMeta(partner);
    const generatedNodes = [
      { id: 1, autor: partner, expressao: 'curiosa', texto: `Professora Emma! Olhe só essa curiosidade sobre: "${title}"!`, proximo: 2 },
      { id: 2, autor: 'professora_emma', expressao: 'alegre', texto: `Nossa, ${partnerMeta.nome}, que pergunta incrível! O que a cientista acha?`, escolhas: [
        { texto: '🌙 Acho que a luz do Sol ilumina partes diferentes!', proximo: 3, hipotese: 'Eu achava que a luz criava as fases.' },
        { texto: '🚀 Acho que a Lua viaja e se esconde no espaço!', proximo: 3, hipotese: 'Eu achava que ela mudava com o movimento.' }
      ]},
      { id: 3, autor: partner, expressao: 'comemorando', texto: 'Fantástico! Vamos investigar e anotar tudo no caderno?', proximo: null }
    ];
    const preview = document.getElementById('new-mission-dialog-preview');
    if (preview) preview.value = JSON.stringify(generatedNodes, null, 2);
    Sound.playClick();
  }

  function renderCategoryOptions() {
    const select = document.getElementById('new-mission-category');
    if (!select) return;
    const current = select.value;
    select.innerHTML = window.EscolaCategories.getAllCategories().map(category =>
      `<option value="${window.EscolaApp.escapeHtml(category.id)}">${window.EscolaApp.escapeHtml(category.icon)} ${window.EscolaApp.escapeHtml(category.name)}</option>`).join('');
    if (current) select.value = current;
  }

  async function handleCreateCategory() {
    const { API, State, Sound, showToast } = window.EscolaApp, field = id => document.getElementById(id);
    try {
      Sound.playClick();
      const result = await API.createCategory({ name: field('new-category-name').value, icon: field('new-category-icon').value, color: field('new-category-color').value });
      if (result?.state?.categories) State.categories = result.state.categories;
      field('new-category-name').value = '';
      renderCategoryOptions();
      window.EscolaBookshelf?.render?.();
      showToast('Categoria criada! O livro dela aparece na estante.');
    } catch (error) {
      showToast(typeof error === 'string' ? error : error?.message || 'Não foi possível criar a categoria.');
    }
  }

  async function handleCreateMission(e) {
    e.preventDefault();
    const { State, API, Sound, switchTab, showToast } = window.EscolaApp;
    const title = document.getElementById('new-mission-title')?.value.trim();
    const category = document.getElementById('new-mission-category')?.value || 'natureza';
    const partner = document.getElementById('new-mission-partner')?.value || window.EscolaApp.Sprites.getDefaultPartnerId();
    const tip = document.getElementById('new-mission-tip')?.value.trim();
    const dialogPreview = document.getElementById('new-mission-dialog-preview')?.value.trim();

    if (!title || !tip) return showToast('⚠️ Preencha o título e a dica de investigação.');

    let parsedDialog = [];
    try { if (dialogPreview) parsedDialog = JSON.parse(dialogPreview); }
    catch (_) { return showToast('⚠️ O roteiro do diálogo tem um erro de formato JSON.'); }

    const categoryInfo = window.EscolaCategories.findCategory(category);
    const payload = {
      id: 'missao-' + Date.now(), title, titulo: title, categoria: category,
      categoriaNome: categoryInfo?.name || 'Ciência', icone: categoryInfo?.icon || '🔍',
      personagemParceiro: partner, dicaInvestigacao: tip, dialogo: parsedDialog.length ? parsedDialog : undefined
    };

    try {
      Sound.playClick();
      const res = await API.createMission(payload);
      if (res?.state?.missions) State.missions = res.state.missions;
      else if (res?.mission) State.missions.push(res.mission);
      showToast('🎉 Nova missão publicada no mural com sucesso!');
      window.EscolaMissionBoard.renderMissionsGrid();
      switchTab('missions');
    } catch (err) {
      console.error('Erro ao criar missão:', err);
      showToast('⚠️ Erro ao salvar missão.');
    }
  }

  window.EscolaEncyclopediaStage = {
    renderBadgesGallery, renderParentsBackstage,
    openStampModal, applyStampToReport, submitQuestionFromBox, generateModelDialog, handleCreateMission, renderCategoryOptions, handleCreateCategory
  };
})();
