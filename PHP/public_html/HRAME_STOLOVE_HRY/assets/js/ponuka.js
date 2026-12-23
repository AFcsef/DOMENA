// Rozbaľovacie menu sa zatvorí klikom mimo alebo klávesou Esc. Bez JavaScriptu funguje, len sa zatvára klikom na meno.
(function () {
  'use strict';
  // bez poslucháča dotyku iPhone nezobrazí stlačený stav (:active)
  document.addEventListener('touchstart', function () {}, { passive: true });
  // živý náhľad farby na stránke Vzhľad (uloží sa až tlačidlom)
  var farba = document.querySelector('input[type=color][name=farba]');
  if (farba) {
    farba.addEventListener('input', function () {
      document.documentElement.style.setProperty('--akcent', farba.value);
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