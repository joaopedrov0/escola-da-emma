/**
 * ============================================================================
 * ESCOLA DA EMMA - PALCO DE DIÁLOGO VISUAL NOVEL (dialog-stage.js)
 * Diálogo Ramificado, Efeito Typewriter, Síntese Procedural e Hipótese
 * ============================================================================
 */

(function () {
  'use strict';

  function openDialogStage(mission) {
    const { State, navigateTo } = window.EscolaApp;
    State.currentMission = mission;
    const rawNodes = Array.isArray(mission.roteiro)
      ? mission.roteiro
      : (Array.isArray(mission.dialogo) ? mission.dialogo : []);
    State.dialog.nodes = rawNodes;
    State.dialog.currentIndex = 0;
    State.dialog.chosenHypothesis = '';

    if (!State.dialog.nodes.length) {
      const partner = mission.personagens?.direita || mission.personagemParceiro || window.EscolaApp.Sprites.getDefaultPartnerId();
      State.dialog.nodes = [
        {
          id: 1,
          autor: partner,
          expressao: 'curiosa',
          texto: `Professora Emma! Temos uma dúvida crucial sobre: "${mission.title || mission.titulo}"!`,
          proximo: 2
        },
        {
          id: 2,
          autor: 'professora_emma',
          expressao: 'alegre',
          texto: 'Que pergunta maravilhosa! Pequena cientista, você aceita investigar esse mistério no laboratório?',
          proximo: null
        }
      ];
    }

    const titleEl = document.getElementById('dialog-modal-mission-title');
    const iconEl = document.getElementById('dialog-modal-icon');
    if (titleEl) titleEl.textContent = mission.title || mission.titulo;
    if (iconEl) iconEl.textContent = mission.icone || '🔍';

    document.getElementById('modal-dialog')?.classList.add('active');
    document.getElementById('screen-dialog')?.classList.add('active');

    if (window.location.hash !== `#/dialogo/${mission.id}`) {
      navigateTo?.(`#/dialogo/${mission.id}`);
    }

    displayDialogNode(State.dialog.nodes[0]?.id ?? 0);
  }

  function updateStageCharacters(author, partnerId, node) {
    const { Sprites } = window.EscolaApp;
    const charLeft = document.getElementById('stage-char-left');
    const charRight = document.getElementById('stage-char-right');

    const isEmmaSpeaking = (author === 'professora_emma');
    const leftExpr = node.expressao_esquerda || (isEmmaSpeaking ? (node.expressao || 'curiosa') : 'neutra');
    const rightExpr = node.expressao_direita || (!isEmmaSpeaking ? (node.expressao || 'animado') : 'neutra');

    if (charLeft) {
      charLeft.innerHTML = Sprites.getCharacterSVG('professora_emma', leftExpr);
      charLeft.classList.toggle('is-speaker', isEmmaSpeaking);
      charLeft.classList.toggle('is-listener', !isEmmaSpeaking);
    }

    if (charRight) {
      charRight.innerHTML = Sprites.getCharacterSVG(partnerId, rightExpr);
      charRight.classList.toggle('is-speaker', !isEmmaSpeaking);
      charRight.classList.toggle('is-listener', isEmmaSpeaking);
    }
  }

  function updateSpeakerTag(author) {
    const { Sprites } = window.EscolaApp;
    const authorMeta = Sprites.getCharacterMeta(author);
    const tagEl = document.getElementById('dialog-speaker-tag');
    const nameEl = document.getElementById('dialog-speaker-name');
    const roleEl = document.getElementById('dialog-speaker-role');

    if (tagEl) tagEl.style.backgroundColor = authorMeta.cor || '#4f46e5';
    if (nameEl) nameEl.textContent = authorMeta.nome || 'Professora Emma';
    if (roleEl) roleEl.textContent = authorMeta.papel || 'Educadora';
  }

  function startTypewriter(fullText, author) {
    const { State, Sound } = window.EscolaApp;
    const btnContinue = document.getElementById('btn-dialog-continue');
    const btnAccept = document.getElementById('btn-dialog-accept');
    const choicesBox = document.getElementById('dialog-choices-container');
    const textContentEl = document.getElementById('dialog-text-content');

    if (btnContinue) btnContinue.style.display = 'none';
    if (btnAccept) btnAccept.style.display = 'none';
    if (choicesBox) choicesBox.style.display = 'none';
    if (textContentEl) textContentEl.textContent = '';

    let charIdx = 0;
    State.dialog.typingTimer = setInterval(() => {
      if (charIdx < fullText.length) {
        State.dialog.displayedText += fullText[charIdx];
        if (textContentEl) textContentEl.textContent = State.dialog.displayedText;
        if (charIdx % 3 === 0 && fullText[charIdx] !== ' ') Sound.playVoiceBlip(author);
        charIdx++;
      } else {
        completeTypewriting();
      }
    }, 28);
  }

  function displayDialogNode(indexOrId) {
    const { State } = window.EscolaApp;
    if (State.dialog.typingTimer) {
      clearInterval(State.dialog.typingTimer);
      State.dialog.typingTimer = null;
    }

    let node = State.dialog.nodes.find(n => n.id == indexOrId);
    if (!node && typeof indexOrId === 'number') {
      node = State.dialog.nodes[indexOrId];
    }

    if (!node) {
      finishDialogAndOpenStudio();
      return;
    }

    State.dialog.currentNode = node;
    State.dialog.isTyping = true;
    State.dialog.fullText = node.texto || node.text || '';
    State.dialog.displayedText = '';

    const author = node.autor || node.speaker || 'professora_emma';
    const partnerId = State.currentMission?.personagens?.direita || State.currentMission?.personagemParceiro || window.EscolaApp.Sprites.getDefaultPartnerId();

    updateStageCharacters(author, partnerId, node);
    updateSpeakerTag(author);
    startTypewriter(State.dialog.fullText, author);
  }

  function renderInteractiveChoices(node, choicesBox) {
    const { State, Sound, escapeHtml } = window.EscolaApp;
    choicesBox.innerHTML = node.escolhas.map((choice, i) => `
      <button class="dialog-choice-btn" data-choice-index="${i}" type="button">
        <span class="choice-number">${i + 1}</span>
        <span>${escapeHtml(choice.texto)}</span>
      </button>
    `).join('');

    choicesBox.style.display = 'flex';

    choicesBox.querySelectorAll('.dialog-choice-btn').forEach((btn) => {
      btn.addEventListener('click', () => {
        const idx = parseInt(btn.getAttribute('data-choice-index'), 10);
        const chosen = node.escolhas[idx];
        if (chosen) {
          Sound.playChoice();
          State.dialog.chosenHypothesis = chosen.hipotese || chosen.preencherHipotese || chosen.texto;
          displayDialogNode(chosen.proximo);
        }
      });
    });
  }

  function completeTypewriting() {
    const { State } = window.EscolaApp;
    if (State.dialog.typingTimer) {
      clearInterval(State.dialog.typingTimer);
      State.dialog.typingTimer = null;
    }
    State.dialog.isTyping = false;
    State.dialog.displayedText = State.dialog.fullText;

    const textContentEl = document.getElementById('dialog-text-content');
    if (textContentEl) textContentEl.textContent = State.dialog.fullText;

    const node = State.dialog.currentNode;
    if (!node) return;

    const choicesBox = document.getElementById('dialog-choices-container');
    if (Array.isArray(node.escolhas) && node.escolhas.length > 0) {
      if (choicesBox) renderInteractiveChoices(node, choicesBox);
      return;
    }

    const btnContinue = document.getElementById('btn-dialog-continue');
    const btnAccept = document.getElementById('btn-dialog-accept');
    const hasNext = (node.proximo !== null && node.proximo !== undefined && !node.isFinal);

    if (hasNext) {
      if (btnContinue) btnContinue.style.display = 'inline-flex';
    } else {
      if (btnAccept) btnAccept.style.display = 'inline-flex';
    }
  }

  function advanceDialog() {
    const { State, Sound } = window.EscolaApp;
    if (State.dialog.isTyping) {
      completeTypewriting();
      return;
    }

    const node = State.dialog.currentNode;
    if (node && node.proximo !== null && node.proximo !== undefined) {
      Sound.playClick();
      displayDialogNode(node.proximo);
    }
  }

  function closeDialogModal() {
    const { State } = window.EscolaApp;
    if (State?.dialog?.typingTimer) {
      clearInterval(State.dialog.typingTimer);
      State.dialog.typingTimer = null;
    }
    document.getElementById('modal-dialog')?.classList.remove('active');
    document.getElementById('screen-dialog')?.classList.remove('active');
  }

  function finishDialogAndOpenStudio() {
    closeDialogModal();
    const { State, navigateTo } = window.EscolaApp;
    const mission = State?.currentMission;
    if (mission) {
      navigateTo?.(`#/estudio/${mission.id}/passo/1`);
      window.EscolaStudioStage?.openReportStudio?.(mission, 1);
    }
  }

  document.addEventListener('DOMContentLoaded', () => {
    document.getElementById('btn-dialog-back')?.addEventListener('click', () => {
      const { Sound, navigateTo } = window.EscolaApp;
      Sound?.playClick?.();
      closeDialogModal();
      navigateTo?.('#/mural');
    });
  });

  window.EscolaDialogStage = {
    openDialogStage,
    displayDialogNode,
    completeTypewriting,
    advanceDialog,
    closeDialogModal,
    finishDialogAndOpenStudio
  };
})();
