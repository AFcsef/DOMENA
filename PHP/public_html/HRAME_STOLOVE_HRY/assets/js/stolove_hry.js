// Modul Stolové hry: živý náhľad pri písaní. Bez JavaScriptu sa náhľad obnoví po uložení.
(function () {
  'use strict';
  Array.prototype.forEach.call(document.querySelectorAll('[data-zrkadlo]'), function (pole) {
    pole.addEventListener('input', function () {
      var cil = document.querySelector('[data-nahlad="' + pole.getAttribute('data-zrkadlo') + '"]');
      if (cil) {
        cil.textContent = pole.value;
        var blok = cil.closest('.sh-popis');
        if (blok) { blok.hidden = pole.value === ''; }
      }
    });
  });
  // riadky vkladaného zoznamu: rovnaké pravidlá ako na serveri (odsadenie, dvojbodka, počet, plus)
  var zoznam = document.querySelector('[data-zoznam]');
  var nahlad = document.querySelector('[data-zoznam-nahlad]');
  if (!zoznam || !nahlad) { return; }
  zoznam.addEventListener('input', function () {
    nahlad.textContent = '';
    var bol = false;
    zoznam.value.split('\n').forEach(function (riadok) {
      var text = riadok.trim();
      if (!text) { return; }
      var li = document.createElement('li');
      var pocet = document.createElement('span');
      pocet.className = 'pocet';
      var pod = bol && /^(\t| {2,})/.test(riadok);
      var m = /^(\d{1,5})\s*(\+)?\s*(?:[x×]\s*)?(\S.*)$/.exec(text);
      if (text.slice(-1) === ':') {
        li.className = 'nadpis';
      } else {
        if (pod) { li.className = 'pod'; }
        if (m && /^\d{1,5}(\s+|\s*\+\s*|\s*[x×]\s+)/.test(text)) {
          pocet.textContent = m[1] + (m[2] || '');
          text = m[3];
        }
      }
      li.appendChild(pocet);
      li.appendChild(document.createTextNode(' ' + text));
      nahlad.appendChild(li);
      bol = true;
    });
  });
})();
// priebežné ukladanie rozpracovanej hry a upozornenie pri odchode s neuloženými zmenami
(function () {
  'use strict';
  var formy = document.querySelectorAll('.sh-form[data-straz], .sh-riadkovy, .sh-vlozit form');
  var neulozene = [];
  var odosiela = false;
  var oznac = function (f) { if (neulozene.indexOf(f) < 0) { neulozene.push(f); } };
  var zrus = function (f) { neulozene = neulozene.filter(function (x) { return x !== f; }); };
  Array.prototype.forEach.call(formy, function (f) {
    f.addEventListener('input', function () { oznac(f); });
    f.addEventListener('change', function () { oznac(f); });
    f.addEventListener('reset', function () { zrus(f); });
  });
  document.addEventListener('submit', function () { odosiela = true; });
  window.addEventListener('beforeunload', function (e) {
    if (!odosiela && neulozene.length) { e.preventDefault(); e.returnValue = ''; }
  });

  var f = document.querySelector('.sh-form[data-auto]');
  if (!f || !window.fetch) { return; }
  var stav = f.querySelector('[data-stav-ulozenia]');
  var casovac = null;
  var bezi = false;
  var znova = false;
  var ulozit = function () {
    if (odosiela || !f.elements.nazov.value.trim()) { return; }
    // novú hru nezaloží, kým sa ešte píše názov
    if (!/[?&]id=/.test(f.getAttribute('action')) && document.activeElement === f.elements.nazov) { return; }
    if (bezi) { znova = true; return; }
    bezi = true;
    var data = new URLSearchParams(new FormData(f));
    data.append('auto', '1');
    var odoslane = data.toString();
    fetch(f.getAttribute('action'), { method: 'POST', body: data, credentials: 'same-origin' })
      .then(function (r) { return r.json(); })
      .then(function (o) {
        if (o.ok) {
          f.elements.verzia.value = o.verzia;
          var adresa = '/HRAME_STOLOVE_HRY/stolove_hry/uprava.php?id=' + o.id;
          f.setAttribute('action', adresa);
          window.history.replaceState(null, '', adresa);
          var teraz = new URLSearchParams(new FormData(f));
          teraz.set('verzia', new URLSearchParams(odoslane).get('verzia'));
          teraz.append('auto', '1');
          if (teraz.toString() === odoslane) { zrus(f); }
          stav.textContent = f.getAttribute('data-ulozene') + ' ' + new Date().toLocaleTimeString('sk-SK', { hour: '2-digit', minute: '2-digit' });
        } else {
          stav.textContent = f.getAttribute('data-neulozene') + ' ' + o.chyba;
        }
      })
      .catch(function () { stav.textContent = f.getAttribute('data-neulozene'); })
      .then(function () { bezi = false; if (znova) { znova = false; ulozit(); } });
  };
  var naplanuj = function () { window.clearTimeout(casovac); casovac = window.setTimeout(ulozit, 2000); };
  f.addEventListener('input', naplanuj);
  f.addEventListener('change', naplanuj);
})();
// výber existujúceho komponentu prepíše názov do poľa, kde sa dá ešte upraviť
document.addEventListener('change', function (e) {
  'use strict';
  var vyber = e.target.closest('[data-existujuci]');
  if (vyber && vyber.value) {
    var pole = vyber.form.elements.nazov;
    pole.value = vyber.value;
    pole.dispatchEvent(new Event('input', { bubbles: true }));
  }
});
// filter Vlastník: hľadanie v zozname, popis „dve mená +N“, zatvorenie klikom mimo
(function () {
  'use strict';
  var blok = document.querySelector('[data-vlastnici]');
  if (!blok) { return; }
  var hladat = blok.querySelector('[data-hladat]');
  var suhrn = blok.querySelector('summary');
  // bez diakritiky a veľkosti písmen
  var kluc = function (s) { return s.normalize('NFD').replace(/[̀-ͯ]/g, '').toLowerCase().trim(); };
  hladat.hidden = false;
  hladat.addEventListener('input', function () {
    var q = kluc(hladat.value), najdene = 0;
    blok.querySelectorAll('li').forEach(function (li) {
      var sedi = kluc(li.querySelector('[data-meno]').textContent).indexOf(q) !== -1;
      li.hidden = !sedi;
      if (sedi) { najdene++; }
    });
    blok.querySelector('[data-nikto]').hidden = najdene > 0;
  });
  // Enter v hľadaní nemá odoslať celý filter
  hladat.addEventListener('keydown', function (e) { if (e.key === 'Enter') { e.preventDefault(); } });
  blok.addEventListener('change', function () {
    var mena = [];
    blok.querySelectorAll('li input:checked').forEach(function (i) { mena.push(i.parentNode.querySelector('[data-meno]').textContent); });
    blok.querySelector('[data-vybrane]').textContent = mena.length ? mena.slice(0, 2).join(', ') : suhrn.getAttribute('data-vsetko');
    var dalsie = blok.querySelector('[data-dalsie]');
    dalsie.textContent = '+' + (mena.length - 2);
    dalsie.hidden = mena.length <= 2;
  });
  document.addEventListener('click', function (e) { if (blok.open && !blok.contains(e.target)) { blok.open = false; } });
  blok.addEventListener('keydown', function (e) { if (e.key === 'Escape' && blok.open) { blok.open = false; suhrn.focus(); } });
}());