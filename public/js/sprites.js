/**
 * Escola da Emma - Biblioteca Central de Sprites e Metadados dos Personagens
 * Exposição global: window.EscolaSprites
 * Personagens embutidos usam SVG procedural (window.EscolaCharacterRenderers).
 * Personagens importados chegam como pacotes (contrato 3.6 do AGENTS.md) via registerCharacterPacks().
 */

(function () {
  'use strict';

  const DEFAULT_MENTOR_ID = 'professora_emma';
  const UNKNOWN_CHARACTER_EMOJI = '👤';

  const BUILTIN_CHARACTERS = {
    professora_emma: {
      id: 'professora_emma', name: 'Professora Emma', role: 'Mentora & Cientista Chefe', emoji: '👩‍🏫',
      color: '#db2777', bgAccent: '#fce7f3', defaultExpression: 'neutra'
    },
    chef_leo: {
      id: 'chef_leo', name: 'Chef Léo', role: 'Cozinheiro da Cantina', emoji: '👨‍🍳',
      color: '#ea580c', bgAccent: '#ffedd5', defaultExpression: 'animado'
    },
    astro_robo: {
      id: 'astro_robo', name: 'Astro', role: 'Robô do Observatório', emoji: '🤖',
      color: '#0284c7', bgAccent: '#e0f2fe', defaultExpression: 'neutro'
    },
    jardineiro_bento: {
      id: 'jardineiro_bento', name: 'Sr. Bento', role: 'Guardião da Horta', emoji: '🌿',
      color: '#16a34a', bgAccent: '#dcfce7', defaultExpression: 'sorrindo'
    }
  };

  const characterPackRegistry = new Map();

  function registerCharacterPacks(packs) {
    characterPackRegistry.clear();
    (packs || []).forEach(pack => characterPackRegistry.set(pack.id, pack));
  }

  function isImportedCharacter(characterId) {
    return characterPackRegistry.has(characterId);
  }

  function findCharacterSource(characterId) {
    return characterPackRegistry.get(characterId) || BUILTIN_CHARACTERS[characterId] || null;
  }

  function buildUnknownCharacterMeta(characterId) {
    return {
      id: characterId, name: characterId, role: 'Personagem', emoji: UNKNOWN_CHARACTER_EMOJI,
      color: '#4f46e5', bgAccent: '#e0e7ff', defaultExpression: 'neutra'
    };
  }

  function getCharacterMeta(characterId) {
    const source = findCharacterSource(characterId);
    if (!source) return buildUnknownCharacterMeta(characterId);
    const { id, name, role, emoji, color, bgAccent, defaultExpression } = source;
    return { id, name, role, emoji: emoji || UNKNOWN_CHARACTER_EMOJI, color, bgAccent, defaultExpression };
  }

  function getCharacterExpressions(characterId) {
    const pack = characterPackRegistry.get(characterId);
    if (pack) return [...new Set([...Object.keys(pack.expressions || {}), ...Object.keys(pack.aliases || {})])];
    return (window.EscolaCharacterRenderers || {})[characterId]?.expressions || [];
  }

  function getCharacterLetter(characterId) {
    return characterPackRegistry.get(characterId)?.letter || null;
  }

  function getAllCharacters() {
    const ids = new Set([...characterPackRegistry.keys(), ...Object.keys(BUILTIN_CHARACTERS)]);
    return [...ids].map(getCharacterMeta);
  }

  function readSchoolState() {
    return window.EscolaApp?.State || {};
  }

  /** Quem faz o papel de mentora (escolhida ao remover a Professora Emma); o núcleo manda no estado. */
  function getMentorId() {
    return readSchoolState().mentorCharacterId || DEFAULT_MENTOR_ID;
  }

  function isRemovedCharacter(characterId) {
    return (readSchoolState().removedCharacterIds || []).includes(characterId);
  }

  /** Os personagens que estão na escola: todos menos os que os pais removeram. */
  function getActiveCharacters() {
    return getAllCharacters().filter(meta => !isRemovedCharacter(meta.id));
  }

  function listPartnerCharacters() {
    return getActiveCharacters().filter(meta => meta.id !== getMentorId());
  }

  function getDefaultPartnerId() {
    return listPartnerCharacters()[0]?.id || getMentorId();
  }

  function escapeAttribute(text) {
    return String(text).replace(/&/g, '&amp;').replace(/"/g, '&quot;').replace(/</g, '&lt;').replace(/>/g, '&gt;');
  }

  function resolvePackImageFile(pack, expression) {
    const key = pack.expressions[expression] ? expression : (pack.aliases?.[expression] || pack.defaultExpression);
    return pack.expressions[key] || pack.expressions[pack.defaultExpression];
  }

  function renderPackImage(pack, expression) {
    const src = pack.assetBase + encodeURIComponent(resolvePackImageFile(pack, expression));
    const alt = escapeAttribute(`${pack.name} (${expression})`);
    return `<img src="${src}" alt="${alt}" class="character-sprite-img" loading="lazy" />`;
  }

  function getCharacterSVG(characterId, expression = 'neutra') {
    const pack = characterPackRegistry.get(characterId);
    if (pack) return renderPackImage(pack, expression);
    const renderer = (window.EscolaCharacterRenderers || {})[characterId];
    return typeof renderer === 'function' ? renderer(expression) : '';
  }

  window.EscolaSprites = {
    getCharacterSVG,
    getCharacterMeta,
    getCharacterExpressions,
    getCharacterLetter,
    getAllCharacters,
    getActiveCharacters,
    getMentorId,
    isRemovedCharacter,
    listPartnerCharacters,
    getDefaultPartnerId,
    isImportedCharacter,
    registerCharacterPacks
  };
})();
