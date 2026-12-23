// Rozbaľovacie menu sa zatvorí klikom mimo alebo klávesou Esc. Bez JavaScriptu funguje, len sa zatvára klikom na meno.
(function () {
  'use strict';
  // bez poslucháča dotyku iPhone nezobrazí stlačený stav (:active)
  document.addEventListener('touchstart', function () {}, { passive: true });
  // živý náhľad na stránkach Vzhľad (uloží sa až tlačidlom)
  var koren = document.documentElement;
  var web = document.getElementById('vzhlad-formular');
  if (web) {
    web.addEventListener('input', function (e) {
      var p = e.target;
      if (p.name === 'farba') {
        koren.removeAttribute('data-farba');
        koren.style.setProperty('--akcent', p.value);
      } else if (p.name === 'pozadie') {
        koren.style.setProperty('--pozadie-stranky', p.value);
      } else if (p.tagName === 'SELECT') {
        koren.setAttribute('data-' + p.name, p.value);
      }
    });
  }
  var osobny = document.getElementById('vzhlad-osobny');
  if (osobny) {
    osobny.addEventListener('input', function (e) {
      var p = e.target;
      if (p.name === 'farba') {
        if (p.value) { koren.setAttribute('data-farba', p.value); } else { koren.removeAttribute('data-farba'); }
      } else if (p.name === 'animacie') {
        if (p.value === '0') { koren.setAttribute('data-animacie', 'nie'); } else { koren.removeAttribute('data-animacie'); }
      } else if (p.tagName === 'SELECT') {
        // prázdna voľba = hodnota webu (nesie ju formulár)
        koren.setAttribute('data-' + p.name, p.value || osobny.getAttribute('data-' + p.name));
      }
    });
  }
  var menu = document.querySelector('details.ponuka');
  if (!menu) {
    return;
  }
  document.addEventListener('click', function (e) {
    if (menu.open && !menu.contains(e.target)) {
      menu.open = false;
    }
  });
  document.addEventListener('keydown', function (e) {
    if (e.key === 'Escape' && menu.open) {
      menu.open = false;
      menu.querySelector('summary').focus();
    }
  });
}());