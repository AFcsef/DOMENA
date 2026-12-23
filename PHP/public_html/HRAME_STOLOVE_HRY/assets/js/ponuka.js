// Rozbaľovacie menu sa zatvorí klikom mimo alebo klávesou Esc. Bez JavaScriptu funguje, len sa zatvára klikom na meno.
(function () {
  'use strict';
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