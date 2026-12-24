/**
 * Escola da Emma - Biblioteca Central de Sprites e Metadados dos Personagens
 * Exposição global: window.EscolaSprites
 * Personagens embutidos usam SVG procedural (window.EscolaCharacterRenderers) ou, como o Diego, uma
 * imagem pronta (`picture`, a mesma para toda expressão; a cópia do jogo é conferida pelos testes).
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
    },
    diego: {
      id: 'diego', name: 'Diego', role: 'Dono da Pizzaria', emoji: '🍕',
      color: '#2f7d5b', bgAccent: '#dcfce7', defaultExpression: 'neutro', picture: 'img/personagens/diego.png'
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

  function isBuiltinCharacter(characterId) {
    return Boolean(BUILTIN_CHARACTERS[characterId]);
  }

  /** Nome, papel e cor que os pais deram a um embutido (um pacote já traz os dele). */
  function findSavedIdentity(characterId) {
    if (characterPackRegistry.has(characterId)) return {};
    return (readSchoolState().characterProfiles || []).find(profile => profile.id === characterId)?.identity || {};
  }

  function getCharacterMeta(characterId) {
    const source = findCharacterSource(characterId);
    if (!source) return buildUnknownCharacterMeta(characterId);
    const { id, name, role, emoji, color, bgAccent, defaultExpression } = { ...source, ...findSavedIdentity(characterId) };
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

  function listBuiltinIds() {
    return Object.keys(BUILTIN_CHARACTERS);
  }

  function getAllCharacters() {
    const ids = new Set([...characterPackRegistry.keys(), ...listBuiltinIds()]);
    return [...ids].map(getCharacterMeta);
  }

  function readSchoolState() {
    return window.EscolaApp?.State || {};
  }

  /** Quem faz o papel de mentora (sempre a Professora Emma, que é fixa); o núcleo manda no estado. */
  function getMentorId() {
    return readSchoolState().mentorCharacterId || DEFAULT_MENTOR_ID;
  }

  /** Personagens com lugar próprio no jogo: não saem da escola, mas trocam de imagem. */
  function isCanonicalCharacter(characterId) {
    return (readSchoolState().canonicalCharacterIds || [DEFAULT_MENTOR_ID]).includes(characterId);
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
    return pack ? renderPackImage(pack, expression) : getBuiltinDrawing(characterId, expression);
  }

  /** O desenho que vem com o app, mesmo que os pais tenham trocado a imagem. */
  function getBuiltinDrawing(characterId, expression = BUILTIN_CHARACTERS[characterId]?.defaultExpression) {
    const renderer = (window.EscolaCharacterRenderers || {})[characterId];
    if (typeof renderer === 'function') return renderer(expression);
    const picture = BUILTIN_CHARACTERS[characterId]?.picture;
    return picture ? `<img src="${picture}" alt="${escapeAttribute(BUILTIN_CHARACTERS[characterId].name)}" class="character-sprite-img" loading="lazy" />` : '';
  }

  window.EscolaSprites = {
    getCharacterSVG,
    getBuiltinDrawing,
    getCharacterMeta,
    getCharacterExpressions,
    getCharacterLetter,
    getAllCharacters,
    getActiveCharacters,
    getMentorId,
    isCanonicalCharacter,
    isRemovedCharacter,
    listPartnerCharacters,
    getDefaultPartnerId,
    isImportedCharacter,
    isBuiltinCharacter,
    listBuiltinIds,
    registerCharacterPacks
  };
})();
