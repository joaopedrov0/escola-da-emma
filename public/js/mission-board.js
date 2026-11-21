/**
 * Escola da Emma - Painel de panfletos (missões) do Mural
 * Exposição global: window.EscolaMissionBoard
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

  function setupMissionBoardListeners() {
    const { State, Sound } = window.EscolaApp;
    const step = (direction) => {
      const total = State.missions.length;
      if (total <= 1) return;
      Sound.playPaperRustle('focus');
      State.missionsPage = (State.missionsPage + direction + total) % total;
      renderMissionsGrid();
    };
    document.getElementById('btn-missions-prev')?.addEventListener('click', () => step(-1));
    document.getElementById('btn-missions-next')?.addEventListener('click', () => step(1));
  }

  window.EscolaMissionBoard = { renderMissionsGrid, setupMissionBoardListeners };
})();
