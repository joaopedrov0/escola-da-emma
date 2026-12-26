/**
 * Escola da Emma - Recomeçar do zero, na Manutenção (window.EscolaSchoolReset)
 * Dois jeitos: apagar tudo, ou apagar a escola e manter os personagens. Três confirmações seguidas
 * (o que sai e o que fica, que não dá para desfazer, e a palavra RECOMEÇAR digitada) antes de apagar.
 * Depois tenta sincronizar na hora; se o jogo estiver desligado, ele apaga quando sincronizar.
 */
(function () {
  'use strict';

  const byId = id => document.getElementById(id);
  const esc = value => window.EscolaApp.escapeHtml(value);
  const CONFIRM_WORD = 'RECOMEÇAR';
  const SCHOOL_PARTS = ['as missões', 'os relatórios e os carimbos', 'as cartas', 'as perguntas do mural', 'as medalhas e o título dela', 'o que ela fez na pizzaria e na oficina'];
  const MODES = {
    manter_personagens: {
      label: 'Apagar a escola e manter os personagens',
      erased: SCHOOL_PARTS,
      kept: ['os personagens, com as imagens e o papel de carta', 'as categorias', 'o nome e a roupa dela', 'as contas do app', 'o pareamento com o jogo']
    },
    tudo: {
      label: 'Apagar tudo',
      erased: [...SCHOOL_PARTS, 'os personagens criados (os que vêm com o app voltam ao original)', 'as categorias novas', 'o nome e a roupa dela'],
      kept: ['as contas do app', 'o pareamento com o jogo']
    }
  };
  let chosenMode = 'manter_personagens', step = 0;

  function renderModeList() {
    byId('reset-mode-list').innerHTML = Object.entries(MODES).map(([mode, info]) =>
      `<label class="reset-mode-option"><input type="radio" name="reset-mode" value="${mode}" ${mode === chosenMode ? 'checked' : ''}> ${esc(info.label)}</label>`).join('');
  }

  const listHTML = items => `<ul>${items.map(item => `<li>${esc(item)}</li>`).join('')}</ul>`;

  function buildStep() {
    const info = MODES[chosenMode];
    if (step === 1) {
      return { title: info.label, next: 'Continuar', body: `<p><strong>Sai:</strong></p>${listHTML(info.erased)}<p><strong>Fica:</strong></p>${listHTML(info.kept)}` };
    }
    if (step === 2) {
      return { title: 'Não dá para desfazer', next: 'Entendi, continuar',
        body: '<p>Os dados apagados não voltam. O jogo também apaga: na hora, se estiver ligado e pareado, ou na próxima sincronização.</p>' };
    }
    return { title: 'Última confirmação', next: 'Apagar agora',
      body: `<label class="form-group"><span>Para apagar, digite <strong>${CONFIRM_WORD}</strong></span><input type="text" id="input-reset-word" autocomplete="off"></label>` };
  }

  function renderStep() {
    const current = buildStep();
    byId('reset-step-count').textContent = `Confirmação ${step} de 3`;
    byId('reset-step-title').textContent = current.title;
    byId('reset-step-body').innerHTML = current.body;
    byId('btn-reset-next').textContent = current.next;
    byId('btn-reset-next').disabled = step === 3;
    byId('input-reset-word')?.addEventListener('input', event => {
      byId('btn-reset-next').disabled = event.target.value.trim().toUpperCase() !== CONFIRM_WORD;
    });
    byId('input-reset-word')?.focus();
  }

  function openResetDialog() {
    chosenMode = document.querySelector('input[name="reset-mode"]:checked')?.value || chosenMode;
    step = 1;
    renderStep();
    byId('modal-reset').classList.add('active');
  }

  function closeResetDialog() {
    step = 0;
    byId('modal-reset').classList.remove('active');
  }

  async function runReset() {
    const { API, applySchoolState, loadCharacterPacks, renderUI, showToast } = window.EscolaApp;
    byId('btn-reset-next').disabled = true;
    try {
      const result = await API.resetSchool(chosenMode, byId('input-reset-word').value.trim());
      if (result?.state) applySchoolState(result.state);
      await loadCharacterPacks();
      closeResetDialog();
      renderUI();
      const reached = await API.syncNow().then(sync => (sync?.outcome?.peers || []).some(peer => peer.ok)).catch(() => false);
      showToast(reached ? 'Pronto: a escola recomeçou aqui e no jogo.' : 'Pronto: a escola recomeçou aqui. O jogo apaga quando sincronizar.');
    } catch (error) {
      byId('btn-reset-next').disabled = false;
      showToast(`Não deu para recomeçar: ${error.message || error}`);
    }
  }

  function advanceReset() {
    if (step < 3) {
      step += 1;
      renderStep();
    } else runReset();
  }

  function setupSchoolReset() {
    renderModeList();
    byId('btn-reset-start').addEventListener('click', openResetDialog);
    byId('btn-reset-cancel').addEventListener('click', closeResetDialog);
    byId('btn-reset-next').addEventListener('click', advanceReset);
  }

  window.EscolaSchoolReset = { setupSchoolReset };
})();
