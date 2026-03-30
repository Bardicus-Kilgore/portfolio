// Bilingual toggle — FR (default) / EN
(function () {
  const btn = document.getElementById('langToggle');
  let lang = localStorage.getItem('lang') || 'fr';

  function apply() {
    document.querySelectorAll('[data-fr]').forEach(el => {
      el.textContent = el.dataset[lang];
    });
    btn.textContent = lang === 'fr' ? 'EN' : 'FR';
    document.documentElement.lang = lang;
    localStorage.setItem('lang', lang);
  }

  btn.addEventListener('click', () => {
    lang = lang === 'fr' ? 'en' : 'fr';
    apply();
  });

  apply();
})();
