/**
 * ============================================================================
 * ESCOLA DA EMMA - GRANDE ENCICLOPÉDIA & BASTIDORES (encyclopedia-stage.js)
 * Mural Paginado, Descobertas Modo Livro, Carimbos, Medalhas e Mentoria
 * ============================================================================
 */

(function () {
  'use strict';

  function renderCarouselMissionCard(mission, pos, index) {
    const { State, Sprites, escapeHtml } = window.EscolaApp;
    const title = mission.title || mission.titulo || 'Missão de Investigação';
    const category = mission.categoria || mission.category || 'natureza';
    const catNome = mission.categoriaNome || mission.categoryNome || 'Ciência Divertida';
    const icone = mission.icone || mission.icon || '🔬';
    const partnerId = mission.personagens?.direita || mission.personagemParceiro || window.EscolaApp.Sprites.getDefaultPartnerId();
    const partnerMeta = Sprites.getCharacterMeta(partnerId);
    const isCompleted = State.reports.some(r => r.missionId === mission.id);
    const isActive = (pos === 'active');

    const heroAvatar = `<div class="mission-avatar-highlight ${isActive ? '' : 'mini'}">
      <div class="partner-avatar-big" title="${escapeHtml(partnerMeta.nome)}">${Sprites.getCharacterSVG(partnerId, isActive ? 'alegre' : 'neutra')}</div>
      ${isActive ? `<div class="emma-avatar-mini" title="Professora Emma">${Sprites.getCharacterSVG('professora_emma', 'alegre')}</div>` : ''}
    </div>`;

    const actionBtn = isActive
      ? `<button class="btn-start-mission is-active-btn" type="button"><span>${isCompleted ? '🔬 Investigar de Novo' : '🔬 Investigar Missão'}</span> ▶</button>`
      : (pos === 'left' ? `<button class="btn-side-mission" type="button">◀ Ver Missão</button>` : `<button class="btn-side-mission" type="button">Ver Missão ▶</button>`);

    return `
      <article class="mission-card carousel-card is-${pos} ${category}" data-pos="${pos}" data-index="${index}" data-id="${escapeHtml(mission.id)}">
        <div class="mission-card-top">
          <span class="mission-category-tag">${icone} ${escapeHtml(catNome)}</span>
          <span class="mission-status-pill ${isCompleted ? 'completed' : 'new'}">${isCompleted ? '✨ Concluída' : '⭐ Nova'}</span>
        </div>
        ${heroAvatar}
        <div class="mission-card-body">
          <h4>${escapeHtml(title)}</h4>
          <p>${escapeHtml(mission.dicaInvestigacao || 'Investigue no laboratório com a Professora Emma!')}</p>
        </div>
        <div class="mission-card-footer">${actionBtn}</div>
      </article>`;
  }

  function renderMissionsGrid() {
    const { State, Sound } = window.EscolaApp;
    const container = document.getElementById('missions-container');
    if (!container) return;

    const total = State.missions.length;
    if (!total) {
      container.innerHTML = '<div style="grid-column:1/-1;text-align:center;padding:30px;color:#64748b;">Nenhuma missão disponível no momento.</div>';
      updateCarouselUI(0, 0);
      return;
    }

    const activeIdx = ((State.missionsPage % total) + total) % total;
    State.missionsPage = activeIdx;
    const leftIdx = (activeIdx - 1 + total) % total;
    const rightIdx = (activeIdx + 1) % total;

    let cardsHTML = '';
    if (total === 1) {
      cardsHTML = renderCarouselMissionCard(State.missions[0], 'active', 0);
    } else {
      cardsHTML = [
        renderCarouselMissionCard(State.missions[leftIdx], 'left', leftIdx),
        renderCarouselMissionCard(State.missions[activeIdx], 'active', activeIdx),
        renderCarouselMissionCard(State.missions[rightIdx], 'right', rightIdx)
      ].join('');
    }
    container.innerHTML = cardsHTML;

    container.querySelectorAll('.carousel-card').forEach((card) => {
      card.addEventListener('click', () => {
        const pos = card.getAttribute('data-pos');
        const idx = parseInt(card.getAttribute('data-index'), 10);
        if (pos === 'left' || pos === 'right') {
          Sound.playClick();
          State.missionsPage = idx;
          renderMissionsGrid();
        } else if (pos === 'active') {
          const mission = State.missions[idx];
          if (mission && window.EscolaDialogStage?.openDialogStage) {
            Sound.playClick();
            window.EscolaDialogStage.openDialogStage(mission);
          }
        }
      });
    });

    updateCarouselUI(activeIdx, total);
  }

  function updateCarouselUI(activeIdx, total) {
    const { State, Sound } = window.EscolaApp;
    const indicator = document.getElementById('missions-page-indicator');
    const btnPrev = document.getElementById('btn-missions-prev');
    const btnNext = document.getElementById('btn-missions-next');
    const dotsContainer = document.getElementById('missions-carousel-dots');

    if (indicator) indicator.textContent = total > 0 ? `Missão ${activeIdx + 1} de ${total}` : '';
    if (btnPrev) btnPrev.disabled = (total <= 1);
    if (btnNext) btnNext.disabled = (total <= 1);

    if (dotsContainer) {
      dotsContainer.innerHTML = total <= 1 ? '' : State.missions.map((_, i) =>
        `<button type="button" class="carousel-dot ${i === activeIdx ? 'active' : ''}" data-idx="${i}" title="Missão ${i + 1}"></button>`
      ).join('');
      dotsContainer.querySelectorAll('.carousel-dot').forEach((dot) => {
        dot.addEventListener('click', () => {
          const target = parseInt(dot.getAttribute('data-idx'), 10);
          if (!isNaN(target) && target !== activeIdx) {
            Sound.playClick();
            State.missionsPage = target;
            renderMissionsGrid();
          }
        });
      });
    }
  }

  function renderReportMediaHTML(report) {
    const audioSrc = window.EscolaApp.resolveMediaUrl(report.audioUrl) || report.audioDataUrl;
    const imageSrc = window.EscolaApp.resolveMediaUrl(report.imageUrl) || report.imageDataUrl;
    const audioHTML = audioSrc ? `
      <div style="margin-top:14px; background:#f8fafc; border:1px solid #e2e8f0; border-radius:12px; padding:12px;">
        <strong style="font-size:14px; color:#475569; display:block; margin-bottom:6px;">🎙️ Áudio da Pequena Cientista:</strong>
        <audio controls src="${audioSrc}" style="width:100%; height:38px;"></audio>
      </div>` : '';
    const imageHTML = imageSrc ? `<div class="report-illustration-frame"><img src="${imageSrc}" alt="Ilustração ou Foto"></div>` :
      `<div style="background:#f8fafc; border:2px dashed #cbd5e1; border-radius:14px; height:180px; display:flex; align-items:center; justify-content:center; color:#94a3b8; font-size:15px; font-weight:700;">🎨 Sem ilustração anexada</div>`;
    return { audioHTML, imageHTML };
  }

  function renderReportStampsHTML(report) {
    const { escapeHtml } = window.EscolaApp;
    const role = window.EscolaAuthSession?.getActiveRole?.() || 'pesquisadora';
    const canStamp = role === 'pais' || role === 'admin';
    const stamps = Array.isArray(report.stamps) ? report.stamps : [];
    const list = stamps.length ? stamps.map(s => `
      <div class="stamp-badge-item" title="${escapeHtml(s.comment || '')}">
        <span class="stamp-icon">${s.stampIcon || '⭐'}</span><span class="stamp-label">${escapeHtml(s.stampLabel || 'Parabéns!')}</span><span class="stamp-author">${escapeHtml(s.author || 'Família')}</span>
      </div>`).join('') : '<span style="font-size:14px;color:#94a3b8;font-style:italic;">Nenhum carimbo ainda.</span>';
    const actionsHTML = canStamp ? `
      <div class="quick-stamp-buttons">
        <button class="btn-quick-stamp" data-report-id="${escapeHtml(report.id)}" data-stamp="brilhante">💡 Brilhante!</button>
        <button class="btn-quick-stamp" data-report-id="${escapeHtml(report.id)}" data-stamp="cientista">🔬 Cientista!</button>
        <button class="btn-quick-stamp" data-report-id="${escapeHtml(report.id)}" data-stamp="incrivel">🌟 Incrível!</button>
        <button class="btn-quick-stamp" data-report-id="${escapeHtml(report.id)}" data-stamp="orgulho">❤️ Orgulho!</button>
      </div>` : '<span class="stamp-readonly-hint">Carimbos recebidos da sua família 💌</span>';
    return `<div class="stamps-section"><div class="stamps-header"><h5>💌 Carimbos Afetivos da Família:</h5>${actionsHTML}</div><div class="stamps-chips-list">${list}</div></div>`;
  }

  function renderSingleReportCard(report) {
    const { State, Sprites, escapeHtml, formatDate } = window.EscolaApp;
    const title = report.missionTitle || report.titulo || 'Descoberta Científica', dateStr = formatDate(report.createdAt || report.data);
    const sName = report.author || State.student.name || 'Emma', emmaFeedback = report.emmaFeedback?.text || report.emmaFeedback || 'Excelente observação científica!';
    const isAdmin = (window.EscolaAuthSession?.getActiveRole?.() || 'pesquisadora') === 'admin';
    const { audioHTML, imageHTML } = renderReportMediaHTML(report);
    const editHTML = isAdmin ? `<button type="button" class="btn-edit-emma-feedback">✏️ Editar Parecer</button><div class="emma-feedback-editor" style="display:none;"><textarea rows="2" class="emma-feedback-input">${escapeHtml(emmaFeedback)}</textarea><button type="button" class="btn-save-emma-feedback" data-report-id="${escapeHtml(report.id)}">Salvar Parecer</button></div>` : '';

    return `
      <article class="report-article-card" data-report-id="${escapeHtml(report.id)}">
        <div class="report-top-meta">
          <div class="report-title-row">
            <span class="report-icon">${report.icone || '🔬'}</span>
            <div>
              <h3>${escapeHtml(title)}</h3>
              <span class="text-muted" style="font-size:14px; font-weight:700;">Publicado por <strong>${escapeHtml(sName)}</strong> • ${escapeHtml(dateStr)} • ${escapeHtml(report.categoryNome || 'Científica')}</span>
            </div>
          </div>
          <button class="btn-icon-soft btn-print-report" data-id="${escapeHtml(report.id)}" title="Imprimir este relatório">🖨️ Imprimir</button>
        </div>
        <div class="report-content-grid">
          <div class="report-text-column">
            ${report.hypothesis ? `<div class="report-hypothesis-box"><span class="label">🤔 Minha Hipótese Inicial:</span><p>"${escapeHtml(report.hypothesis)}"</p></div>` : ''}
            <div class="report-discovery-box"><span class="label">🔬 O Que Eu Descobri:</span><p>${escapeHtml(report.discoveryText || report.descoberta || '')}</p></div>
            ${audioHTML}
            <div class="emma-feedback-card">
              <div class="emma-feedback-avatar">${Sprites.getCharacterSVG('professora_emma', 'alegre')}</div>
              <div class="emma-feedback-content"><h5>Professora Emma diz:</h5><p>"${escapeHtml(emmaFeedback)}"</p>${editHTML}</div>
            </div>
          </div>
          <div class="report-media-column">
            ${imageHTML}
            ${renderReportStampsHTML(report)}
          </div>
        </div>
      </article>`;
  }

  function attachReportFeedbackEditorListeners(container) {
    const { State, API, Sound, showToast } = window.EscolaApp;
    container.querySelectorAll('.btn-edit-emma-feedback').forEach(btn => {
      btn.addEventListener('click', () => {
        const ed = btn.parentElement.querySelector('.emma-feedback-editor');
        if (ed) ed.style.display = ed.style.display === 'none' ? 'flex' : 'none';
      });
    });
    container.querySelectorAll('.btn-save-emma-feedback').forEach(btn => {
      btn.addEventListener('click', async () => {
        const text = btn.parentElement.querySelector('.emma-feedback-input')?.value?.trim();
        if (!text) return;
        const res = await API.addEmmaFeedback(btn.getAttribute('data-report-id'), text);
        if (res?.state?.reports) State.reports = res.state.reports;
        Sound.playChoice();
        showToast('Parecer da Professora Emma atualizado! 👩‍🏫');
        renderEncyclopediaReports();
      });
    });
  }

  function renderEncyclopediaReports() {
    const { State, switchTab } = window.EscolaApp;
    const container = document.getElementById('reports-container');
    if (!container) return;

    const total = State.reports.length;
    if (!total) {
      container.innerHTML = `
        <div style="background:#ffffff; border:2px dashed #cbd5e1; border-radius:18px; padding:40px 20px; text-align:center;">
          <div style="font-size:48px; margin-bottom:8px;">📚</div>
          <h3 style="color:#334155; margin-bottom:6px;">A Grande Enciclopédia ainda está em branco!</h3>
          <p style="color:#64748b; font-size:15px; max-width:480px; margin:0 auto 16px;">Escolha uma missão no mural e publique o seu primeiro mini-relatório científico aqui!</p>
          <button class="btn-start-mission" id="btn-go-first-mission" style="margin:0 auto;">Ir para as Missões 🚀</button>
        </div>`;
      document.getElementById('btn-go-first-mission')?.addEventListener('click', () => switchTab('missions'));
      updateReportPaginationUI(0, 0);
      return;
    }

    const sortedReports = [...State.reports].reverse();
    if (State.encyclopediaPage >= sortedReports.length) State.encyclopediaPage = sortedReports.length - 1;
    if (State.encyclopediaPage < 0) State.encyclopediaPage = 0;

    const report = sortedReports[State.encyclopediaPage];
    container.innerHTML = renderSingleReportCard(report);

    container.querySelectorAll('.btn-quick-stamp').forEach((btn) => {
      btn.addEventListener('click', (e) => {
        e.stopPropagation();
        openStampModal(btn.getAttribute('data-report-id'), btn.getAttribute('data-stamp'));
      });
    });

    container.querySelectorAll('.btn-print-report').forEach((btn) => {
      btn.addEventListener('click', () => window.print());
    });
    attachReportFeedbackEditorListeners(container);
    updateReportPaginationUI(State.encyclopediaPage + 1, sortedReports.length);
  }

  function updateReportPaginationUI(current, total) {
    const indicator = document.getElementById('report-page-indicator');
    const btnPrev = document.getElementById('btn-report-prev'), btnNext = document.getElementById('btn-report-next');
    if (indicator) indicator.textContent = total > 0 ? `Descoberta ${current} de ${total}` : '';
    if (btnPrev) { btnPrev.disabled = (current <= 1); btnPrev.style.display = (total <= 1) ? 'none' : 'inline-flex'; }
    if (btnNext) { btnNext.disabled = (current >= total); btnNext.style.display = (total <= 1) ? 'none' : 'inline-flex'; }
    if (indicator) indicator.style.display = (total <= 1) ? 'none' : 'inline';
  }

  function setupPaginationListeners() {
    const { State, Sound, navigateTo } = window.EscolaApp;
    document.getElementById('btn-missions-prev')?.addEventListener('click', () => {
      const total = State.missions.length;
      if (total > 1) {
        Sound.playClick();
        State.missionsPage = (State.missionsPage - 1 + total) % total;
        renderMissionsGrid();
      }
    });
    document.getElementById('btn-missions-next')?.addEventListener('click', () => {
      const total = State.missions.length;
      if (total > 1) {
        Sound.playClick();
        State.missionsPage = (State.missionsPage + 1) % total;
        renderMissionsGrid();
      }
    });

    document.getElementById('btn-report-prev')?.addEventListener('click', () => {
      if (State.encyclopediaPage > 0) {
        Sound.playClick();
        State.encyclopediaPage--;
        navigateTo(`#/enciclopedia/${State.encyclopediaPage}`);
      }
    });
    document.getElementById('btn-report-next')?.addEventListener('click', () => {
      if (State.encyclopediaPage < State.reports.length - 1) {
        Sound.playClick();
        State.encyclopediaPage++;
        navigateTo(`#/enciclopedia/${State.encyclopediaPage}`);
      }
    });
  }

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
      renderEncyclopediaReports();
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

    const catNames = { natureza: 'Natureza & Animais', cozinha: 'Cozinha Científica', espaco: 'Espaço & Máquinas', corpo: 'Corpo Humano' };
    const icons = { natureza: '🌱', cozinha: '🍳', espaco: '🚀', corpo: '🫀' };
    const payload = {
      id: 'missao-' + Date.now(), title, titulo: title, categoria: category,
      categoriaNome: catNames[category] || 'Ciência', icone: icons[category] || '🔍',
      personagemParceiro: partner, dicaInvestigacao: tip, dialogo: parsedDialog.length ? parsedDialog : undefined
    };

    try {
      Sound.playClick();
      const res = await API.createMission(payload);
      if (res?.state?.missions) State.missions = res.state.missions;
      else if (res?.mission) State.missions.push(res.mission);
      showToast('🎉 Nova missão publicada no mural com sucesso!');
      renderMissionsGrid();
      switchTab('missions');
    } catch (err) {
      console.error('Erro ao criar missão:', err);
      showToast('⚠️ Erro ao salvar missão.');
    }
  }

  window.EscolaEncyclopediaStage = {
    renderMissionsGrid, renderEncyclopediaReports, renderBadgesGallery, renderParentsBackstage,
    setupPaginationListeners, openStampModal, applyStampToReport, submitQuestionFromBox, generateModelDialog, handleCreateMission
  };
})();
