/**
 * Escola da Emma - Página Missões do app dos pais (window.EscolaMissionsPage)
 * Lista das missões publicadas (cada uma com Editar e Apagar) e o formulário de missão: categoria (ou
 * categoria nova), dica e o roteiro da cena em texto com prévia ao vivo (EscolaMissionScriptPreview).
 * Editar enche o mesmo formulário com a missão; apagar pede um segundo clique, e os relatórios dela ficam.
 */
(function () {
  'use strict';

  const byId = id => document.getElementById(id);
  const esc = value => window.EscolaApp.escapeHtml(value);
  let fromQuestion = null, editingMissionId = null;

  function missionSpeakers(mission) {
    const roteiro = Array.isArray(mission.roteiro) ? mission.roteiro : [];
    const ids = [...new Set(roteiro.map(node => node.speaker || node.autor).filter(Boolean))];
    return ids.map(id => window.EscolaSprites.getCharacterMeta(id).name).join(', ') || '—';
  }

  function renderMissionsTable() {
    const { State } = window.EscolaApp, body = byId('missions-table-body');
    const rows = [...State.missions].reverse().map(mission => {
      const reportCount = State.reports.filter(report => report.missionId === mission.id).length;
      return `<tr><td><strong>${esc(mission.icone || '')} ${esc(mission.titulo || mission.title)}</strong><br><span class="text-muted">${esc(mission.dicaInvestigacao || '')}</span></td>
        <td>${esc(mission.categoriaNome || '')}</td><td>${esc(missionSpeakers(mission))}</td><td>${reportCount}</td>
        <td class="admin-table-actions"><button type="button" class="btn" data-edit-mission="${esc(mission.id)}">Editar</button>
          <button type="button" class="btn btn-danger" data-delete-mission="${esc(mission.id)}">Apagar</button></td></tr>`;
    });
    body.innerHTML = rows.join('') || '<tr><td colspan="5" class="text-muted">Nenhuma missão ainda.</td></tr>';
  }

  function renderCategoryOptions() {
    const select = byId('new-mission-category'), current = select.value;
    select.innerHTML = window.EscolaCategories.getAllCategories().map(category =>
      `<option value="${esc(category.id)}">${esc(category.icon)} ${esc(category.name)}</option>`).join('');
    if (current) select.value = current;
  }

  function renderFromQuestionNotice() {
    const notice = byId('mission-from-question');
    notice.hidden = !fromQuestion;
    notice.textContent = fromQuestion ? `Esta missão responde à pergunta dela: "${fromQuestion.text}". Ao publicar, a pergunta sai do mural.` : '';
  }

  function renderFormMode() {
    byId('mission-form-title').textContent = editingMissionId ? 'Editar missão' : 'Nova missão';
    byId('btn-mission-submit').textContent = editingMissionId ? 'Salvar mudanças' : 'Publicar missão';
    byId('btn-mission-cancel-edit').hidden = !editingMissionId;
  }

  function renderMissionsPage() {
    renderMissionsTable();
    renderCategoryOptions();
    renderFromQuestionNotice();
    renderFormMode();
    window.EscolaMissionScriptPreview.refreshScriptPreview();
  }

  function startEditingMission(missionId) {
    const mission = window.EscolaApp.State.missions.find(item => item.id === missionId), Sprites = window.EscolaSprites;
    if (!mission) return;
    editingMissionId = missionId;
    fromQuestion = null;
    byId('new-mission-title').value = mission.titulo || mission.title || '';
    byId('new-mission-category').value = mission.categoria || '';
    byId('new-mission-summary').value = mission.resumo || '';
    byId('new-mission-tip').value = mission.dicaInvestigacao || '';
    byId('mission-script-input').value = window.EscolaMissionScript.writeMissionScript(mission.roteiro, Sprites.getActiveCharacters(), Sprites.getMentorId());
    renderMissionsPage();
    byId('form-create-mission').scrollIntoView({ block: 'start' });
  }

  function stopEditingMission() {
    editingMissionId = null;
    resetMissionForm();
    renderMissionsPage();
  }

  async function deleteMission(button) {
    const { API, State, applySchoolState, showToast, renderUI } = window.EscolaApp, missionId = button.dataset.deleteMission;
    if (!window.EscolaCharactersRoster.confirmOnButton(button, 'Clique de novo para apagar')) return;
    const reportCount = State.reports.filter(report => report.missionId === missionId).length;
    try {
      const result = await API.deleteMission(missionId);
      if (result?.state) applySchoolState(result.state);
      if (editingMissionId === missionId) stopEditingMission();
      renderUI();
      showToast(`Missão apagada. Ela sai do mural na próxima sincronização${reportCount ? '; os relatórios dela continuam na estante' : ''}.`);
    } catch (error) {
      showToast(error.message || 'Não foi possível apagar a missão.');
    }
  }

  function handleTableClick(event) {
    const edit = event.target.closest('[data-edit-mission]'), remove = event.target.closest('[data-delete-mission]');
    if (edit) startEditingMission(edit.dataset.editMission);
    else if (remove) deleteMission(remove);
  }

  function fillModelScript() {
    const partner = window.EscolaSprites.getCharacterMeta(window.EscolaSprites.getDefaultPartnerId());
    const mentor = window.EscolaSprites.getCharacterMeta(window.EscolaSprites.getMentorId());
    byId('mission-script-input').value = window.EscolaMissionScript.buildModelScript(byId('new-mission-title').value.trim(), partner.name, mentor.name);
    window.EscolaMissionScriptPreview.refreshScriptPreview();
  }

  function startMissionFromQuestion(question) {
    fromQuestion = { id: question.id, text: question.questionText || '' };
    byId('new-mission-title').value = fromQuestion.text;
    if (!byId('mission-script-input').value.trim()) fillModelScript();
    window.EscolaApp.navigateTo('missoes');
    setTimeout(() => byId('form-create-mission').scrollIntoView({ block: 'start' }), 50);
  }

  async function handleCreateCategory() {
    const { API, applySchoolState, showToast } = window.EscolaApp;
    try {
      const result = await API.createCategory({ name: byId('new-category-name').value, icon: byId('new-category-icon').value, color: byId('new-category-color').value });
      if (result?.state) applySchoolState(result.state);
      byId('new-category-name').value = '';
      renderCategoryOptions();
      if (result?.category?.id) byId('new-mission-category').value = result.category.id;
      showToast('Categoria criada. Ela vira um livro novo na estante do jogo.');
    } catch (error) {
      showToast(error.message || 'Não foi possível criar a categoria.');
    }
  }

  function buildMissionPayload(scriptResult) {
    const category = window.EscolaCategories.findCategory(byId('new-mission-category').value);
    const partner = scriptResult.partnerId || window.EscolaSprites.getDefaultPartnerId(), title = byId('new-mission-title').value.trim();
    return {
      titulo: title, categoria: category?.id || 'natureza', categoriaNome: category?.name || 'Ciência', icone: category?.icon || '🔍', cor: category?.color,
      resumo: byId('new-mission-summary').value.trim() || undefined, dicaInvestigacao: byId('new-mission-tip').value.trim(),
      personagemParceiro: partner, personagens: { esquerda: window.EscolaSprites.getMentorId(), direita: partner },
      roteiro: scriptResult.nodes, fromQuestionId: editingMissionId ? undefined : fromQuestion?.id
    };
  }

  function findFormProblem(scriptResult) {
    if (!byId('new-mission-title').value.trim()) return 'Escreva o título da missão.';
    if (!byId('new-mission-tip').value.trim()) return 'Escreva a dica prática.';
    if (scriptResult.problems.length) return `O roteiro tem ${scriptResult.problems.length} problema(s); veja a lista abaixo dele.`;
    return '';
  }

  function resetMissionForm() {
    ['new-mission-title', 'new-mission-summary', 'new-mission-tip', 'mission-script-input'].forEach(id => { byId(id).value = ''; });
    fromQuestion = null;
  }

  async function handleCreateMission(event) {
    event.preventDefault();
    const { API, applySchoolState, showToast, renderUI } = window.EscolaApp;
    const scriptResult = window.EscolaMissionScriptPreview.readScriptResult(), problem = findFormProblem(scriptResult);
    if (problem) return showToast(problem);
    try {
      const payload = buildMissionPayload(scriptResult), wasEditing = Boolean(editingMissionId);
      const result = wasEditing ? await API.updateMission(editingMissionId, payload) : await API.createMission(payload);
      if (result?.state) applySchoolState(result.state);
      editingMissionId = null;
      resetMissionForm();
      renderUI();
      showToast(wasEditing ? 'Missão salva. A mudança chega ao mural na próxima sincronização.' : 'Missão publicada. Ela aparece no mural da casa depois da sincronização.');
    } catch (error) {
      showToast(error.message || 'Não foi possível publicar a missão.');
    }
  }

  function setupMissionsPage() {
    window.EscolaMissionScriptPreview.attachScriptPreview({
      textarea: byId('mission-script-input'), preview: byId('mission-script-preview'),
      speakers: byId('mission-script-speakers'), problems: byId('mission-script-problems')
    });
    byId('btn-mission-model-script').addEventListener('click', fillModelScript);
    byId('btn-create-category').addEventListener('click', handleCreateCategory);
    byId('form-create-mission').addEventListener('submit', handleCreateMission);
    byId('btn-mission-cancel-edit').addEventListener('click', stopEditingMission);
    byId('missions-table-body').addEventListener('click', handleTableClick);
  }

  window.EscolaMissionsPage = { setupMissionsPage, renderMissionsPage, startMissionFromQuestion };
})();
