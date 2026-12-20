/**
 * Escola da Emma - Categorias (window.EscolaCategories)
 * Fonte única das categorias de missão (cada uma vira um livro na estante do jogo): as embutidas mais as criadas pelo admin.
 * Categoria: { id, name, icon, color }.
 */
(function () {
  'use strict';

  const BUILTIN_CATEGORIES = [
    { id: 'natureza', name: 'Natureza & Animais', icon: '🌱', color: '#3c5a28' },
    { id: 'cozinha', name: 'Cozinha Científica', icon: '🍳', color: '#8a2f2a' },
    { id: 'espaco', name: 'Espaço & Máquinas', icon: '🚀', color: '#2f3e66' },
    { id: 'corpo', name: 'Corpo Humano', icon: '🫀', color: '#6e3a5c' },
    { id: 'invencoes', name: 'Física & Invenções', icon: '🧊', color: '#7a5412' }
  ];

  function getAllCategories() {
    const custom = window.EscolaApp.State.categories || [];
    return [...BUILTIN_CATEGORIES, ...custom.filter(item => !BUILTIN_CATEGORIES.some(base => base.id === item.id))];
  }

  function findCategory(categoryId) {
    return getAllCategories().find(item => item.id === categoryId) || null;
  }

  window.EscolaCategories = { getAllCategories, findCategory };
})();
