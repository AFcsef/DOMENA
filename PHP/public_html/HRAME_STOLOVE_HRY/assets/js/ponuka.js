// Rozbaľovacie menu sa zatvorí klikom mimo alebo klávesou Esc. Bez JavaScriptu funguje, len sa zatvára klikom na meno.
(function () {
  'use strict';
  // bez poslucháča dotyku iPhone nezobrazí stlačený stav (:active)
  document.addEventListener('touchstart', function () {}, { passive: true });
  // úprava v riadku (ceruzka) a živý náhľad vzhľadu (uloží sa až tlačidlom ✓)
  var koren = document.documentElement;
  var mena = ['data-rezim', 'data-pismo', 'data-velkost', 'data-zaoblenie', 'data-hustota', 'data-farba', 'data-animacie'];
  var povodne = mena.map(function (m) { return koren.getAttribute(m); });
  // ľavá lišta: na širokom okne sa voľba zbalená/rozbalená pamätá v cookie, na úzkom sa rozbalí cez obsah
  var obal = document.querySelector('.obal[data-lista]');
  var lista = obal && obal.querySelector('.bok nav');
  if (lista) {
    var popisy;
    var siroke = window.matchMedia('(min-width: 60rem)');
    var zavriet = function () { obal.classList.remove('lista-otvorena'); popisy(); };
    obal.querySelector('.lista-prepinac').addEventListener('click', function () {
      if (!siroke.matches) { obal.classList.toggle('lista-otvorena'); popisy(); return; }
      var stav = obal.getAttribute('data-lista') === 'z' ? 'r' : 'z';
      obal.setAttribute('data-lista', stav);
      popisy();
      document.cookie = 'lista=' + stav + '; path=/HRAME_STOLOVE_HRY/; max-age=31536000; SameSite=Lax' + (location.protocol === 'https:' ? '; Secure' : '');
    });
    document.addEventListener('click', function (e) { if (!e.target.closest('.bok')) { zavriet(); } });
    document.addEventListener('keydown', function (e) { if (e.key === 'Escape') { zavriet(); } });
    siroke.addEventListener('change', zavriet);
    // zbalená lišta ukáže názov položky v bubline
    popisy = function () {
      var uzka = lista.clientWidth < 96;
      Array.prototype.forEach.call(obal.querySelectorAll('.bok a, .lista-prepinac'), function (p) {
        var texty = Array.prototype.filter.call(p.querySelectorAll('.lista-text'), function (s) { return getComputedStyle(s).display !== 'none'; });
        if ((uzka || p.classList.contains('lista-prepinac')) && texty.length) { p.setAttribute('data-popis', texty[0].textContent); } else { p.removeAttribute('data-popis'); p.removeAttribute('title'); }
      });
    };
    if (window.ResizeObserver) { new ResizeObserver(popisy).observe(lista); }
    popisy();
    // poloha posunu lišty sa pamätá medzi stránkami; zvýraznená položka ostane vždy viditeľná
    try { lista.scrollTop = Number(sessionStorage.getItem('lista-poloha')) || 0; } catch (x) { /* súkromný režim */ }
    var aktualna = lista.querySelector('a[aria-current=page]');
    if (aktualna) {
      var a = aktualna.getBoundingClientRect();
      var n = lista.getBoundingClientRect();
      if (a.top < n.top) { lista.scrollTop -= n.top - a.top; } else if (a.bottom > n.bottom) { lista.scrollTop += a.bottom - n.bottom; }
    }
    lista.addEventListener('scroll', function () {
      try { sessionStorage.setItem('lista-poloha', String(lista.scrollTop)); } catch (x) { /* súkromný režim */ }
    }, { passive: true });
  }
  // matica oprávnení: počet zapnutých v hlavičke modulu
  document.addEventListener('change', function (e) {
    var modul = e.target.closest('.matica .modul');
    if (modul) {
      var stitok = modul.querySelector('.pocet-zapnutych');
      stitok.textContent = stitok.textContent.replace(/\d+/, modul.querySelectorAll('input[type=checkbox]:checked').length);
    }
  });
  // matica oprávnení: rozbaliť alebo zbaliť všetky moduly naraz (bez JavaScriptu sa otvárajú po jednom klikom)
  var vsetko = document.querySelector('.vsetko-moduly');
  if (vsetko) {
    var moduly = Array.prototype.slice.call(document.querySelectorAll('.matica .modul'));
    var popis = function () {
      vsetko.textContent = vsetko.getAttribute(moduly.every(function (m) { return m.open; }) ? 'data-zbalit' : 'data-rozbalit');
    };
    vsetko.hidden = false;
    vsetko.addEventListener('click', function () {
      var otvor = !moduly.every(function (m) { return m.open; });
      moduly.forEach(function (m) { m.open = otvor; });
      popis();
    });
    moduly.forEach(function (m) { m.addEventListener('toggle', popis); });
  }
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
// bubliny pri ikonkách: názov a vysvetlenie; myšou po čase zo správy, na telefóne podržaním prsta.
// Bez JavaScriptu ostane popis prehliadača.
(function () {
  'use strict';
  var hodnota = document.documentElement.getAttribute('data-bublina');
  var oneskorenie = Number(hodnota === null ? 700 : hodnota);
  var bublina = document.createElement('div');
  var nazov = document.createElement('strong');
  var vysvetlenie = document.createElement('span');
  var casovac = null;
  var skryvanie = null;
  var prvok = null;
  var prst = false;
  var podrzane = null;
  var zaciatok = null;
  bublina.className = 'bublinka';
  bublina.setAttribute('role', 'tooltip');
  bublina.hidden = true;
  bublina.appendChild(nazov);
  bublina.appendChild(vysvetlenie);
  document.body.appendChild(bublina);

  function najdi(cil) {
    var el = cil && cil.closest ? cil.closest('[title], [data-popis]') : null;
    if (!el) { return null; }
    if (el.hasAttribute('title')) {
      var popis = el.getAttribute('title');
      var viac = el.getAttribute('data-vysvetlenie');
      el.setAttribute('data-popis', popis);
      el.setAttribute('aria-description', viac ? popis + '. ' + viac : popis);
      el.removeAttribute('title');
    }
    el.classList.add('s-popisom');
    return el;
  }
  function skry() {
    window.clearTimeout(casovac);
    window.clearTimeout(skryvanie);
    if (prvok) { prvok.classList.remove('s-bublinou'); }
    bublina.hidden = true;
    prvok = null;
  }
  function ukaz(el) {
    var viac = el.getAttribute('data-vysvetlenie');
    nazov.textContent = el.getAttribute('data-popis');
    vysvetlenie.textContent = viac || '';
    vysvetlenie.hidden = !viac;
    bublina.hidden = false;
    el.classList.add('s-bublinou');
    var r = el.getBoundingClientRect();
    var sirka = document.documentElement.clientWidth;
    var stred = r.left + r.width / 2;
    var vlavo = Math.max(6, Math.min(sirka - bublina.offsetWidth - 6, stred - bublina.offsetWidth / 2));
    var hore = r.top - bublina.offsetHeight - 10;
    bublina.classList.toggle('pod', hore < 4);
    bublina.style.left = vlavo + 'px';
    bublina.style.top = (hore < 4 ? r.bottom + 10 : hore) + 'px';
    bublina.style.setProperty('--hrot', Math.max(12, Math.min(bublina.offsetWidth - 12, stred - vlavo)) + 'px');
  }

  document.addEventListener('pointerdown', function (e) {
    prst = e.pointerType === 'touch';
    podrzane = null;
    skry();
    if (!prst) { return; }
    var el = najdi(e.target);
    if (!el) { return; }
    prvok = el;
    zaciatok = { x: e.clientX, y: e.clientY };
    casovac = window.setTimeout(function () { podrzane = el; ukaz(el); }, 400);
  });
  document.addEventListener('pointermove', function (e) {
    if (prst && zaciatok && !podrzane && Math.abs(e.clientX - zaciatok.x) + Math.abs(e.clientY - zaciatok.y) > 10) { skry(); }
  });
  function pust() {
    if (!prst) { return; }
    zaciatok = null;
    if (podrzane) { skryvanie = window.setTimeout(skry, 2000); } else { window.clearTimeout(casovac); }
  }
  document.addEventListener('pointerup', pust);
  document.addEventListener('pointercancel', pust);
  document.addEventListener('contextmenu', function (e) { if (prst && najdi(e.target)) { e.preventDefault(); } });
  // po podržaní sa ikonka nespustí, krátke ťuknutie funguje normálne
  document.addEventListener('click', function (e) {
    if (podrzane && podrzane.contains(e.target)) {
      e.preventDefault();
      e.stopImmediatePropagation();
      podrzane = null;
      return;
    }
    skry();
  }, true);

  document.addEventListener('mouseover', function (e) {
    if (prst) { return; }
    var el = najdi(e.target);
    if (!el || el === prvok) { return; }
    skry();
    prvok = el;
    casovac = window.setTimeout(function () { ukaz(el); }, oneskorenie);
  });
  document.addEventListener('mousemove', function () { if (prst && !zaciatok && !podrzane) { prst = false; } });
  document.addEventListener('mouseout', function (e) {
    if (!prst && prvok && !(e.relatedTarget && prvok.contains(e.relatedTarget))) { skry(); }
  });
  document.addEventListener('focusin', function (e) {
    if (!e.target.matches(':focus-visible')) { return; }
    var el = najdi(e.target);
    if (!el) { return; }
    skry();
    prvok = el;
    casovac = window.setTimeout(function () { ukaz(el); }, oneskorenie);
  });
  document.addEventListener('focusout', function () { if (!prst) { skry(); } });
  document.addEventListener('keydown', function (e) { if (e.key === 'Escape') { skry(); } });
  window.addEventListener('scroll', skry, true);
  // ikonky sa pripravia vopred, aby podržanie prsta neotvorilo ponuku prehliadača
  document.querySelectorAll('[title]').forEach(najdi);
}());

// Počet znakov a najviac povolených pri textových poliach (limit je ten istý maxlength, ktorý stráži aj server a databáza).
// Kódy, heslá, prihlásenie a hľadanie počítadlo nemajú.
(function () {
  'use strict';
  var vyber = 'textarea[maxlength], input[maxlength][type=text], input[maxlength][type=email]';
  var bez = '[autocomplete=one-time-code], [inputmode=numeric], [data-bez-pocitadla]';
  var polia = [];
  document.querySelectorAll(vyber).forEach(function (pole) {
    if (pole.matches(bez)) { return; }
    var pocet = document.createElement('span');
    pocet.className = 'drobne pocitadlo';
    function prepocitaj() { pocet.textContent = pole.value.length + ' / ' + pole.getAttribute('maxlength'); }
    pole.addEventListener('input', prepocitaj);
    prepocitaj();
    pole.insertAdjacentElement('afterend', pocet);
    polia.push(prepocitaj);
    var limit = pole.hasAttribute('data-pocitadlo') && pole.form && pole.form.querySelector('[data-limit]');
    if (limit) { limit.hidden = true; }
  });
  // po zrušení úpravy (✕) sa pole vráti na pôvodnú hodnotu, počet tiež
  document.addEventListener('reset', function () {
    window.setTimeout(function () { polia.forEach(function (f) { f(); }); });
  });
}());

// V zoznamoch vedie na detail celý riadok. Klávesnicou sa používa odkaz v mene; ovládacie prvky v riadku fungujú samostatne.
(function () {
  'use strict';
  function odkazRiadku(e) {
    var riadok = e.target.closest('tr.klik');
    if (!riadok || e.target.closest('a, button, input, select, textarea, label, summary, details, form, .bez-popisu')) { return null; }
    if (riadok.querySelector('details[open]') || String(window.getSelection())) { return null; }
    return riadok.querySelector('a.riadok-odkaz');
  }
  document.addEventListener('click', function (e) {
    var a = odkazRiadku(e);
    if (!a || e.button !== 0) { return; }
    if (e.ctrlKey || e.metaKey || e.shiftKey) { window.open(a.href, '_blank', 'noopener'); } else { a.click(); }
  });
  document.addEventListener('auxclick', function (e) {
    var a = e.button === 1 ? odkazRiadku(e) : null;
    if (a) { window.open(a.href, '_blank', 'noopener'); }
  });
})();

// Viacriadkové polia sa prispôsobia dĺžke textu; jednoriadkové texty sa len zalamujú (Enter nevloží nový riadok).
(function () {
  'use strict';
  var vlastna = window.CSS && CSS.supports && CSS.supports('field-sizing', 'content');
  function uprav(pole) {
    if (vlastna || !pole.offsetParent || pole.dataset.rucne) { return; }
    pole.style.height = 'auto';
    pole.style.height = (pole.scrollHeight + 2) + 'px';
  }
  var polia = document.querySelectorAll('textarea');
  polia.forEach(function (pole) {
    uprav(pole);
    pole.addEventListener('input', function () { uprav(pole); });
    var vyska = 0;
    pole.addEventListener('pointerdown', function () { vyska = pole.offsetHeight; });
    pole.addEventListener('pointerup', function () { if (vyska && pole.offsetHeight !== vyska) { pole.dataset.rucne = '1'; } });
    if (pole.hasAttribute('data-jeden-riadok')) {
      pole.addEventListener('keydown', function (e) {
        if (e.key === 'Enter') { e.preventDefault(); if (pole.form) { pole.form.requestSubmit(); } }
      });
    }
  });
  document.addEventListener('toggle', function (e) {
    if (e.target.open) { e.target.querySelectorAll('textarea').forEach(uprav); }
  }, true);
}());

// Ponuka počtu záznamov na stranu: hláška pri čísle mimo 1 – 200, zatvorenie klávesou Esc a klikom mimo.
(function () {
  'use strict';
  document.querySelectorAll('.str-vlastny').forEach(function (formular) {
    var pole = formular.querySelector('input[type=number]');
    var tlacidlo = formular.querySelector('button');
    var chyba = formular.querySelector('.str-chyba');
    pole.addEventListener('input', function () {
      var zle = !pole.checkValidity();
      chyba.hidden = !zle;
      tlacidlo.disabled = zle;
    });
  });
  function zatvor(okrem) {
    document.querySelectorAll('.str-volba[open]').forEach(function (d) { if (d !== okrem) { d.open = false; } });
  }
  document.addEventListener('click', function (e) { zatvor(e.target.closest('.str-volba')); });
  document.addEventListener('keydown', function (e) { if (e.key === 'Escape') { zatvor(null); } });
}());
