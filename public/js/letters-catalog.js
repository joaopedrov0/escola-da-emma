/**
 * Escola da Emma - Catálogo do Correio (window.EscolaLettersCatalog)
 * Papéis, tintas, letras e adesivos (cada item com `unlock`: regra de conquista, ver letters-unlocks.js) e o perfil de carta de cada
 * personagem: assinatura, selo de cera, brasão, tinta, letra e saudações. O perfil é dado do personagem.
 */

(function () {
  'use strict';

  const PAPERS = {
    caderno: { label: 'Caderno', dark: false, defaultInk: 'azul', defaultFont: 'patrick', unlock: null },
    pergaminho: { label: 'Pergaminho', dark: false, defaultInk: 'marrom', defaultFont: 'kalam', unlock: null },
    estrelado: { label: 'Estrelado', dark: true, defaultInk: 'dourado', defaultFont: 'patrick', unlock: { badge: 'astronoma_curiosa' } },
    botanico: { label: 'Botânico', dark: false, defaultInk: 'verde', defaultFont: 'patrick', unlock: { badge: 'amiga_natureza' } }
  };

  const INKS = {
    azul: { label: 'Azul caneta', color: '#1f3f8f', onDark: '#a9c8ff', unlock: null },
    preto: { label: 'Preto', color: '#26221d', onDark: '#f3efe2', unlock: null },
    marrom: { label: 'Sépia', color: '#4a2a14', onDark: '#e8c9a0', unlock: null },
    verde: { label: 'Verde', color: '#2e5a36', onDark: '#a6e3ae', unlock: { badge: 'amiga_natureza' } },
    roxo: { label: 'Roxo', color: '#5b3a8c', onDark: '#d8bcff', unlock: { badge: 'cientista_voz' } },
    vermelho: { label: 'Vermelho', color: '#9b2c2c', onDark: '#ffaaa5', unlock: { badge: 'botanica_cozinha' } },
    dourado: { label: 'Dourado', color: '#8a6a12', onDark: '#f4e7a8', unlock: { reports: 3 } }
  };

  const FONTS = {
    patrick: { label: 'Letra de forma', family: "'Patrick Hand', cursive", scale: 1, unlock: null },
    kalam: { label: 'Caligrafia', family: "'Kalam', cursive", scale: 1, unlock: null },
    schoolbell: { label: 'Escolar', family: "'Schoolbell', cursive", scale: 0.95, unlock: { badge: 'primeira_descoberta' } },
    indie: { label: 'Divertida', family: "'Indie Flower', cursive", scale: 0.95, unlock: { badge: 'ilustradora_cientifica' } },
    caveat: { label: 'Bilhete', family: "'Caveat', cursive", scale: 1.2, unlock: { reports: 2 } }
  };

  const STICKERS = {
    estrela: { label: 'Estrela', emblem: 'estrela', color: '#c9921a', unlock: null },
    coracao: { label: 'Coração', emblem: 'coracao', color: '#c0394f', unlock: null },
    lupa: { label: 'Lupa', emblem: 'lupa', color: '#7a2e2e', unlock: { badge: 'primeira_descoberta' } },
    tomate: { label: 'Tomate', emblem: 'tomate', color: '#c0392b', unlock: { badge: 'botanica_cozinha' } },
    foguete: { label: 'Foguete', emblem: 'foguete', color: '#2f5fb0', unlock: { badge: 'astronoma_curiosa' } },
    folha: { label: 'Folha', emblem: 'folha', color: '#3f8a4e', unlock: { badge: 'amiga_natureza' } },
    microscopio: { label: 'Microscópio', emblem: 'microscopio', color: '#6a45a0', unlock: { badge: 'cientista_voz' } },
    atomo: { label: 'Átomo', emblem: 'atomo', color: '#1f7a8c', unlock: { badge: 'ilustradora_cientifica' } },
    coruja: { label: 'Coruja', emblem: 'coruja', color: '#7a5230', unlock: { reports: 2 } },
    coroa: { label: 'Coroa', emblem: 'coroa', color: '#c9921a', unlock: { reports: 3 } }
  };

  const BUILTIN_LETTER_PROFILES = {
    professora_emma: {
      addressName: 'Profª Emma', greetingTo: 'Querida Professora Emma,', replyGreeting: 'Querida {nome},', closing: 'Com admiração científica,',
      signature: 'Professora Emma', tagline: 'Laboratório da Escola da Emma', crestEmblem: 'coruja', sealEmblem: 'coruja', sealColor: '#8c1f2a', inkId: 'marrom', fontId: 'kalam'
    },
    chef_leo: {
      addressName: 'Chef Léo', greetingTo: 'Querido Chef Léo,', replyGreeting: 'Querida {nome},', closing: 'Bom apetite científico,',
      signature: 'Chef Léo', tagline: 'Cantina da Escola', crestEmblem: 'tomate', sealEmblem: 'tomate', sealColor: '#b03a2a', inkId: 'vermelho', fontId: 'schoolbell'
    },
    astro_robo: {
      addressName: 'Astro', greetingTo: 'Olá, Astro!', replyGreeting: 'Olá, {nome}!', closing: 'Bipe de carinho,',
      signature: 'Astro', tagline: 'Observatório da Escola', crestEmblem: 'foguete', sealEmblem: 'foguete', sealColor: '#2a4f93', inkId: 'azul', fontId: 'patrick'
    },
    jardineiro_bento: {
      addressName: 'Sr. Bento', greetingTo: 'Querido Sr. Bento,', replyGreeting: 'Querida {nome},', closing: 'Com carinho da horta,',
      signature: 'Sr. Bento', tagline: 'Horta da Escola', crestEmblem: 'folha', sealEmblem: 'folha', sealColor: '#2d6a3e', inkId: 'verde', fontId: 'indie'
    }
  };

  const isHexColor = value => typeof value === 'string' && /^#[0-9a-fA-F]{6}$/.test(value);

  function buildGenericLetterProfile(meta) {
    return {
      addressName: meta.name, greetingTo: `Olá, ${meta.name}!`, replyGreeting: 'Olá, {nome}!', closing: 'Um abraço,',
      signature: meta.name, tagline: 'Escola da Emma', crestEmblem: 'estrela', sealEmblem: 'estrela', sealColor: meta.color, inkId: 'marrom', fontId: 'kalam'
    };
  }

  function getCharacterLetterProfile(characterId) {
    const Sprites = window.EscolaSprites, Art = window.EscolaLettersArt, meta = Sprites.getCharacterMeta(characterId);
    const saved = (window.EscolaApp.State.characterProfiles || []).find(item => item.id === characterId)?.letter || {};
    const profile = { ...buildGenericLetterProfile(meta), ...(BUILTIN_LETTER_PROFILES[characterId] || {}), ...(Sprites.getCharacterLetter(characterId) || {}), ...saved };
    if (!Art.EMBLEMS[profile.crestEmblem]) profile.crestEmblem = 'estrela';
    if (!Art.EMBLEMS[profile.sealEmblem]) profile.sealEmblem = 'estrela';
    if (!isHexColor(profile.sealColor)) profile.sealColor = isHexColor(meta.color) ? meta.color : '#8c1f2a';
    if (!INKS[profile.inkId]) profile.inkId = 'marrom';
    if (!FONTS[profile.fontId]) profile.fontId = 'kalam';
    return profile;
  }

  function resolveWriting({ paper, inkId, fontId }) {
    const paperInfo = PAPERS[paper] || PAPERS.caderno;
    const ink = INKS[inkId] || INKS[paperInfo.defaultInk], font = FONTS[fontId] || FONTS[paperInfo.defaultFont];
    return { inkColor: paperInfo.dark ? ink.onDark : ink.color, fontFamily: font.family, fontScale: font.scale };
  }

  function buildWritingStyleAttribute(options) {
    const writing = resolveWriting(options);
    return `--ink:${writing.inkColor};--hand:${writing.fontFamily};--font-scale:${writing.fontScale}`;
  }

  function fillGreeting(template, name) {
    return template.replace('{nome}', name);
  }

  window.EscolaLettersCatalog = {
    PAPERS, INKS, FONTS, STICKERS, getCharacterLetterProfile, resolveWriting, buildWritingStyleAttribute, fillGreeting
  };
})();
