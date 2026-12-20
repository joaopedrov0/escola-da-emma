/**
 * Escola da Emma - Catálogo do Correio (window.EscolaLettersCatalog)
 * Papéis, tintas, letras e adesivos (cada item com `unlock`: regra de conquista, ver letters-unlocks.js) e o perfil de carta de cada
 * personagem: assinatura, selo de cera, brasão, tinta, letra e saudações. O perfil é dado do personagem.
 */

(function () {
  'use strict';

  // Catálogos vêm de data/letters-catalog.json (fonte única), entregues pelo núcleo em state.lettersCatalog.
  // Os objetos são preenchidos no lugar por applyLettersCatalog, então quem já os desestruturou vê os dados.
  const PAPERS = {}, INKS = {}, FONTS = {}, STICKERS = {}, BUILTIN_LETTER_PROFILES = {};
  let genericLetterProfile = {};

  function replaceContents(target, source) {
    Object.keys(target).forEach(key => delete target[key]);
    Object.assign(target, source || {});
  }

  function applyLettersCatalog(catalog) {
    if (!catalog) return;
    replaceContents(PAPERS, catalog.papers);
    replaceContents(INKS, catalog.inks);
    replaceContents(FONTS, catalog.fonts);
    replaceContents(STICKERS, catalog.stickers);
    replaceContents(BUILTIN_LETTER_PROFILES, catalog.builtinLetterProfiles);
    genericLetterProfile = catalog.genericLetterProfile || {};
    window.EscolaLettersArt.applyStampCatalog(catalog.stamps);
  }

  const isHexColor = value => typeof value === 'string' && /^#[0-9a-fA-F]{6}$/.test(value);

  function buildGenericLetterProfile(meta) {
    const fill = value => String(value).replaceAll('{nomePersonagem}', meta.name).replaceAll('{corPersonagem}', meta.color);
    return Object.fromEntries(Object.entries(genericLetterProfile).map(([key, value]) => [key, fill(value)]));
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
    PAPERS, INKS, FONTS, STICKERS, applyLettersCatalog, getCharacterLetterProfile, resolveWriting, buildWritingStyleAttribute, fillGreeting
  };
})();
