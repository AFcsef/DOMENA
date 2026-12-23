// Rozbaľovacie menu sa zatvorí klikom mimo alebo klávesou Esc. Bez JavaScriptu funguje, len sa zatvára klikom na meno.
(function () {
  'use strict';
  // bez poslucháča dotyku iPhone nezobrazí stlačený stav (:active)
  document.addEventListener('touchstart', function () {}, { passive: true });
  // úprava v riadku (ceruzka) a živý náhľad vzhľadu (uloží sa až tlačidlom ✓)
  var koren = document.documentElement;
  var mena = ['data-rezim', 'data-pismo', 'data-velkost', 'data-zaoblenie', 'data-hustota', 'data-farba', 'data-animacie'];
  var povodne = mena.map(function (m) { return koren.getAttribute(m); });
  function obnovNahlad() {
    mena.forEach(function (m, i) {
      if (povodne[i] === null) { koren.removeAttribute(m); } else { koren.setAttribute(m, povodne[i]); }
    });
    koren.style.removeProperty('--akcent');
    koren.style.removeProperty('--pozadie-stranky');
  }
  function zavri(uprava) {
    var formy = uprava.querySelectorAll('form');
    Array.prototype.forEach.call(formy, function (f) { f.reset(); });
    uprava.open = false;
    obnovNahlad();
    uprava.querySelector('summary').focus();
  }
  document.addEventListener('click', function (e) {
    var zrus = e.target.closest('.uprava .zrus');
    if (zrus) {
      e.preventDefault();
      zavri(zrus.closest('.uprava'));
      return;
    }
    var bodka = e.target.closest('[data-nastav]');
    if (bodka) {
      var vstup = bodka.closest('form').querySelector('input[type=color]');
      vstup.value = bodka.getAttribute('data-nastav');
      vstup.dispatchEvent(new Event('input', { bubbles: true }));
    }
  });
  // ukladá sa: krúžok a druhé kliknutie už nič neurobí; uložené: krátko svetlozelená fajka pri tej istej položke
  var FAJKA = 'M5 12.5l4.5 4.5L19 7.5';
  document.addEventListener('submit', function (e) {
    var uprava = e.target.closest('.uprava');
    if (!uprava) { return; }
    var tlacidlo = e.target.querySelector('.potvrd');
    if (tlacidlo) {
      if (tlacidlo.classList.contains('uklada')) { e.preventDefault(); return; }
      tlacidlo.classList.add('uklada');
    }
    try { sessionStorage.setItem('ulozene', location.pathname + '|' + uprava.querySelector('summary').getAttribute('aria-label')); } catch (x) { /* súkromný režim */ }
  });
  (function () {
    var kluc = null;
    try { kluc = sessionStorage.getItem('ulozene'); sessionStorage.removeItem('ulozene'); } catch (x) { return; }
    if (!kluc || !document.querySelector('.hlaska')) { return; }
    Array.prototype.forEach.call(document.querySelectorAll('summary.ceruzka'), function (s) {
      if (location.pathname + '|' + s.getAttribute('aria-label') !== kluc) { return; }
      var cesta = s.querySelector('path');
      var povodna = cesta.getAttribute('d');
      cesta.setAttribute('d', FAJKA);
      s.classList.add('ulozene');
      setTimeout(function () { cesta.setAttribute('d', povodna); s.classList.remove('ulozene'); }, 1500);
    });
  }());
  document.addEventListener('keydown', function (e) {
    var uprava = e.key === 'Escape' && e.target.closest('.uprava[open]');
    if (uprava) { zavri(uprava); }
  });
  Array.prototype.forEach.call(document.querySelectorAll('.uprava [data-len-js]'), function (p) { p.hidden = false; });
  document.addEventListener('input', function (e) {
    var p = e.target;
    var nahlad = p.closest('[data-nahlad]');
    if (!nahlad) { return; }
    if (p.name === 'farba' && p.type === 'color') {
      koren.removeAttribute('data-farba');
      koren.style.setProperty('--akcent', p.value);
    } else if (p.name === 'pozadie') {
      koren.style.setProperty('--pozadie-stranky', p.value);
    } else if (p.name === 'farba') {
      if (p.value) { koren.setAttribute('data-farba', p.value); } else { koren.removeAttribute('data-farba'); }
    } else if (p.name === 'animacie') {
      if (p.value === '0') { koren.setAttribute('data-animacie', 'nie'); } else { koren.removeAttribute('data-animacie'); }
    } else if (p.tagName === 'SELECT') {
      // prázdna voľba = hodnota webu (nesie ju obal stránky)
      koren.setAttribute('data-' + p.name, p.value || nahlad.getAttribute('data-' + p.name));
    }
  });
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