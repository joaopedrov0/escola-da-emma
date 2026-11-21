/**
 * Escola da Emma - Biblioteca Central de Sprites e Metadados dos Personagens
 * Exposição global: window.EscolaSprites
 * Personagens embutidos usam SVG procedural (window.EscolaCharacterRenderers).
 * Personagens importados chegam como pacotes (contrato 3.6 do AGENTS.md) via registerCharacterPacks().
 */

(function () {
  'use strict';

  const MENTOR_CHARACTER_ID = 'professora_emma';
  const UNKNOWN_CHARACTER_EMOJI = '👤';

  const BUILTIN_CHARACTERS = {
    professora_emma: {
      id: 'professora_emma', name: 'Professora Emma', role: 'Mentora & Cientista Chefe', emoji: '👩‍🏫',
      color: '#db2777', bgAccent: '#fce7f3', defaultExpression: 'neutra',
      voice: { pitch: 520, jitter: 25, type: 'triangle', filterFreq: 3200, duration: 0.046, gain: 0.28 }
    },
    chef_leo: {
      id: 'chef_leo', name: 'Chef Léo', role: 'Cozinheiro da Cantina', emoji: '👨‍🍳',
      color: '#ea580c', bgAccent: '#ffedd5', defaultExpression: 'animado',
      voice: { pitch: 310, jitter: 20, type: 'sine', filterFreq: 2200, duration: 0.052, gain: 0.32 }
    },
    astro_robo: {
      id: 'astro_robo', name: 'Astro', role: 'Robô do Observatório', emoji: '🤖',
      color: '#0284c7', bgAccent: '#e0f2fe', defaultExpression: 'neutro',
      voice: { pitch: 660, jitter: 35, type: 'square', filterFreq: 1800, duration: 0.044, gain: 0.22 }
    },
    jardineiro_bento: {
      id: 'jardineiro_bento', name: 'Sr. Bento', role: 'Guardião da Horta', emoji: '🌿',
      color: '#16a34a', bgAccent: '#dcfce7', defaultExpression: 'sorrindo',
      voice: { pitch: 260, jitter: 15, type: 'triangle', filterFreq: 1800, duration: 0.054, gain: 0.34 }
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

  function getVoiceProfile(characterId) {
    return findCharacterSource(characterId)?.voice || BUILTIN_CHARACTERS[MENTOR_CHARACTER_ID].voice;
  }

  function getCharacterLetter(characterId) {
    return characterPackRegistry.get(characterId)?.letter || null;
  }

  function getAllCharacters() {
    const ids = new Set([...characterPackRegistry.keys(), ...Object.keys(BUILTIN_CHARACTERS)]);
    return [...ids].map(getCharacterMeta);
  }

  function listPartnerCharacters() {
    return getAllCharacters().filter(meta => meta.id !== MENTOR_CHARACTER_ID);
  }

  function getDefaultPartnerId() {
    return listPartnerCharacters()[0]?.id || MENTOR_CHARACTER_ID;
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
    getVoiceProfile,
    getCharacterLetter,
    getAllCharacters,
    listPartnerCharacters,
    getDefaultPartnerId,
    isImportedCharacter,
    registerCharacterPacks
  };
})();
