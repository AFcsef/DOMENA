// Modul Stolové hry: živý náhľad pri písaní. Bez JavaScriptu sa náhľad obnoví po uložení.
(function () {
  'use strict';
  Array.prototype.forEach.call(document.querySelectorAll('[data-zrkadlo]'), function (pole) {
    pole.addEventListener('input', function () {
      var cil = document.querySelector('[data-nahlad="' + pole.getAttribute('data-zrkadlo') + '"]');
      if (cil) {
        cil.textContent = '';
        // prológ (odsek celý v úvodzovkách) kurzívou, ako na stránke hry
        pole.value.split(/\r?\n/).forEach(function (riadok, i) {
          if (i) { cil.appendChild(document.createTextNode('\n')); }
          var uzol = document.createTextNode(riadok);
          if (/^[ \t]*„[^„“]+“[ \t]*$/.test(riadok)) {
            var s = document.createElement('span');
            s.className = 'sh-prolog';
            s.appendChild(uzol);
            uzol = s;
          }
          cil.appendChild(uzol);
        });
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
// výber viacerých hodnôt (druh hry, vlastník): hľadanie v zozname, popis vybraných mien, zatvorenie klikom mimo
Array.prototype.forEach.call(document.querySelectorAll('[data-viac]'), function (blok) {
  'use strict';
  var hladat = blok.querySelector('[data-hladat]');
  var suhrn = blok.querySelector('summary');
  // bez diakritiky a veľkosti písmen
  var kluc = function (s) { return s.normalize('NFD').replace(/[̀-ͯ]/g, '').toLowerCase().trim(); };
  if (hladat) {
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
  }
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
});
// autori a výrobcovia: vybrané meno sa pridá do poľa (bez opakovania)
document.addEventListener('change', function (e) {
  'use strict';
  var vyber = e.target.closest('[data-pridat]');
  if (!vyber || !vyber.value) { return; }
  var pole = document.getElementById(vyber.getAttribute('data-pridat'));
  var mena = pole.value.split(',').map(function (s) { return s.trim(); }).filter(Boolean);
  if (mena.indexOf(vyber.value) === -1) { mena.push(vyber.value); }
  pole.value = mena.join(', ');
  vyber.value = '';
  pole.dispatchEvent(new Event('input', { bubbles: true }));
});
// hlavná stránka: filter sa použije tlačidlom; po zmene voľby už neplatí počet na tlačidle
(function () {
  'use strict';
  var f = document.querySelector('[data-filter]');
  if (!f) { return; }
  f.addEventListener('change', function (e) {
    var pocet = f.querySelector('[data-pocet]');
    if (e.target.id !== 'sh-filtre' && pocet) { pocet.hidden = true; }
    if (e.target.id === 'vek') {
      var vek = Number(e.target.value), kruh = f.querySelector('[data-vek-kruh]');
      f.querySelector('[data-vek-nic]').hidden = vek > 0;
      kruh.hidden = !vek;
      kruh.querySelector('text').textContent = vek ? vek + '+' : '';
    }
  });
  var prepinac = document.getElementById('sh-filtre');
  document.addEventListener('keydown', function (e) { if (e.key === 'Escape') { prepinac.checked = false; } });
}());
// editor: zoznam „do“ ponúka len hodnoty od zvolenej hodnoty „od“
(function () {
  'use strict';
  [['hraci', 'hraci_max'], ['hraci_od', 'hraci_do'], ['minuty_od', 'minuty_do'], ['rok_originalu', 'rok_originalu_do']].forEach(function (par) {
    var od = document.getElementById(par[0]);
    var po = document.getElementById(par[1]);
    if (!od || !po || od.tagName !== 'SELECT') { return; }
    var obmedz = function () {
      var min = Number(od.value);
      Array.prototype.forEach.call(po.options, function (o) {
        var zla = o.value !== '' && o.value !== '0' && (od.value === '' || Number(o.value) < min);
        o.hidden = zla;
        o.disabled = zla;
      });
      if (po.selectedOptions[0] && po.selectedOptions[0].disabled) { po.value = ''; }
    };
    od.addEventListener('change', obmedz);
    obmedz();
  });
})();

// editor: „Vrátiť zmeny“ obnoví formulár do stavu po otvorení stránky (po potvrdení)
(function () {
  'use strict';
  var tlacidlo = document.querySelector('[data-vratit]');
  if (!tlacidlo) { return; }
  var f = tlacidlo.form;
  tlacidlo.hidden = false;
  tlacidlo.addEventListener('click', function () {
    if (!window.confirm(tlacidlo.getAttribute('data-vratit'))) { return; }
    f.reset();
    Array.prototype.forEach.call(f.querySelectorAll('[data-zrkadlo]'), function (p) { p.dispatchEvent(new Event('input', { bubbles: true })); });
    ['hraci_od', 'minuty_od', 'rok_originalu'].forEach(function (id) {
      var p = document.getElementById(id);
      if (p) { p.dispatchEvent(new Event('change', { bubbles: true })); }
    });
    // rozpracovaná hra sa priebežne ukladá, preto sa musí uložiť aj vrátený stav
    f.dispatchEvent(new Event('change', { bubbles: true }));
  });
})();
// formulár editora sa odošle len raz: ďalšie kliknutie počas ukladania nič neurobí
(function () {
  'use strict';
  document.addEventListener('submit', function (e) {
    var f = e.target;
    if (e.defaultPrevented || !f.querySelector('input[name=raz]')) { return; }
    if (f.classList.contains('sh-odosiela')) { e.preventDefault(); return; }
    f.classList.add('sh-odosiela');
  });
  window.addEventListener('pageshow', function () {
    Array.prototype.forEach.call(document.querySelectorAll('.sh-odosiela'), function (f) { f.classList.remove('sh-odosiela'); });
  });
}());

// Galéria obrázkov: tri bloky naraz, nekonečné točenie (šípky, koliesko, myš aj prst), klik otvorí celú obrazovku.
(function () {
  'use strict';
  Array.prototype.forEach.call(document.querySelectorAll('[data-galeria]'), function (gal) {
    var pas = gal.querySelector('.gal-pas');
    var okno = gal.querySelector('.gal-okno');
    var odkazy = [].map.call(pas.querySelectorAll('a'), function (a) { return { adresa: a.getAttribute('href'), popis: a.firstChild.alt }; });
    var n = odkazy.length;
    var spat = gal.querySelector('.gal-spat'), dalej = gal.querySelector('.gal-dalej');
    var pocet = gal.querySelector('.gal-pocet'), bodky = gal.querySelector('.gal-bodky');
    var tahane = null, bezi = false, posunute = false;

    function sirka() { return pas.children[1] ? pas.children[1].offsetLeft - pas.children[0].offsetLeft : okno.clientWidth; }
    function viditelne() { return Math.max(1, Math.round(okno.clientWidth / sirka())); }
    function toci() { return n > viditelne(); }
    function prve() { return +pas.children[0].getAttribute('data-i'); }
    function posun(x, plynulo) { pas.style.transition = plynulo ? 'transform .3s ease' : 'none'; pas.style.transform = 'translateX(' + x + 'px)'; }

    function stav() {
      var t = toci(), v = viditelne();
      spat.hidden = dalej.hidden = pocet.hidden = bodky.hidden = !t;
      gal.classList.toggle('gal-toci', t);
      if (!t) { return; }
      var od = prve();
      pocet.textContent = gal.getAttribute('data-pocet').replace('{od}', od + 1).replace('{do}', (od + v - 1) % n + 1).replace('{spolu}', n);
      bodky.textContent = '';
      for (var i = 0; i < n; i++) {
        var b = bodky.appendChild(document.createElement('span'));
        var kde = (i - od + n) % n;
        b.className = kde === 0 ? 'prva' : (kde < v ? 'vidno' : '');
      }
    }

    function krok(smer) {
      if (bezi || tahane || !toci()) { return; }
      bezi = true;
      var w = sirka();
      if (smer < 0) { pas.insertBefore(pas.lastElementChild, pas.firstElementChild); posun(-w, false); pas.offsetWidth; posun(0, true); } else { posun(-w, true); }
      setTimeout(function () {
        if (smer > 0) { pas.appendChild(pas.firstElementChild); }
        posun(0, false);
        bezi = false;
        stav();
      }, 320);
    }

    spat.addEventListener('click', function () { krok(-1); });
    dalej.addEventListener('click', function () { krok(1); });
    okno.addEventListener('wheel', function (e) {
      if (!toci()) { return; }
      var d = Math.abs(e.deltaX) > Math.abs(e.deltaY) ? e.deltaX : e.deltaY;
      if (d) { e.preventDefault(); krok(d > 0 ? 1 : -1); }
    }, { passive: false });

    // ťahanie: počas neho stojí pred viditeľnými jeden predošlý obrázok
    okno.addEventListener('pointerdown', function (e) {
      if (e.button !== 0 || bezi) { return; }
      posunute = false;
      tahane = { x: e.clientX, zaciatok: e.clientX, zaklad: false, id: e.pointerId };
    });
    okno.addEventListener('pointermove', function (e) {
      if (!tahane || e.pointerId !== tahane.id) { return; }
      if (!posunute && Math.abs(e.clientX - tahane.zaciatok) < 6) { return; }
      posunute = true;
      if (!toci()) { return; }
      var w = sirka();
      if (!tahane.zaklad) { pas.insertBefore(pas.lastElementChild, pas.firstElementChild); tahane.zaklad = true; okno.setPointerCapture(e.pointerId); }
      var dx = e.clientX - tahane.x;
      while (dx <= -w) { pas.appendChild(pas.firstElementChild); tahane.x -= w; dx += w; }
      while (dx >= w) { pas.insertBefore(pas.lastElementChild, pas.firstElementChild); tahane.x += w; dx -= w; }
      posun(-w + dx, false);
    });
    function pust(e) {
      if (!tahane || e.pointerId !== tahane.id) { return; }
      var t = tahane;
      tahane = null;
      if (!t.zaklad) { return; }
      var w = sirka(), dx = e.clientX - t.x;
      bezi = true;
      var kam = dx < -w / 5 ? 1 : (dx > w / 5 ? -1 : 0);
      posun(-w - kam * w, true);
      setTimeout(function () {
        if (kam >= 0) { pas.appendChild(pas.firstElementChild); }
        if (kam > 0) { pas.appendChild(pas.firstElementChild); }
        posun(0, false);
        bezi = false;
        stav();
      }, 320);
    }
    okno.addEventListener('pointerup', pust);
    okno.addEventListener('pointercancel', pust);

    // celá obrazovka
    function velka(i) {
      var d = document.createElement('dialog');
      d.className = 'gal-velka';
      var obr = d.appendChild(document.createElement('img'));
      var cislo = d.appendChild(document.createElement('p'));
      function ukaz(k) { i = (k + n) % n; obr.src = odkazy[i].adresa; obr.alt = odkazy[i].popis; cislo.textContent = (i + 1) + ' / ' + n; }
      function tlacidlo(trieda, znak, popis, co) {
        var b = d.appendChild(document.createElement('button'));
        b.type = 'button'; b.className = trieda; b.textContent = znak; b.title = popis; b.setAttribute('aria-label', popis);
        b.addEventListener('click', co);
      }
      tlacidlo('gal-zavriet', '✕', gal.getAttribute('data-zavriet'), function () { d.close(); d.remove(); });
      if (n > 1) {
        tlacidlo('gal-v-spat', '‹', gal.getAttribute('data-predosly'), function () { ukaz(i - 1); });
        tlacidlo('gal-v-dalej', '›', gal.getAttribute('data-dalsi'), function () { ukaz(i + 1); });
      }
      var x = null;
      d.addEventListener('pointerdown', function (e) { x = e.clientX; });
      d.addEventListener('pointerup', function (e) {
        if (x === null) { return; }
        var dx = e.clientX - x; x = null;
        if (Math.abs(dx) > 50 && n > 1) { ukaz(i + (dx < 0 ? 1 : -1)); } else if (e.target === d) { d.close(); d.remove(); }
      });
      d.addEventListener('wheel', function (e) { e.preventDefault(); if (n > 1 && e.deltaY) { ukaz(i + (e.deltaY > 0 ? 1 : -1)); } }, { passive: false });
      d.addEventListener('keydown', function (e) { if (e.key === 'ArrowLeft') { ukaz(i - 1); } if (e.key === 'ArrowRight') { ukaz(i + 1); } });
      d.addEventListener('close', function () { d.remove(); });
      document.body.appendChild(d);
      ukaz(i);
      d.showModal();
    }
    pas.addEventListener('click', function (e) {
      var a = e.target.closest('a');
      if (!a) { return; }
      e.preventDefault();
      if (!posunute) { velka(+a.parentNode.getAttribute('data-i')); }
      posunute = false;
    });

    gal.classList.add('gal-js');
    window.addEventListener('resize', stav);
    stav();
  });

  // správa obrázkov: poradie ťahaním, pridanie po jednom súbore (preto bez obmedzenia počtu)
  var zoznam = document.querySelector('[data-poradie-obrazkov]');
  if (!zoznam) { return; }
  zoznam.classList.add('so-js');
  var forma = document.querySelector('[data-poradie-form]');
  var karta = null, duch = null, od = null, uchop = null, povodne = '';
  function poradie() { return [].map.call(zoznam.querySelectorAll('.so-karta'), function (k) { return k.getAttribute('data-id'); }).join(','); }
  function pohyb(e) {
    if (!duch) {
      if (Math.abs(e.clientX - od.x) < 5 && Math.abs(e.clientY - od.y) < 5) { return; }
      var r = karta.getBoundingClientRect(), u = karta.querySelector('.rm-uchop').getBoundingClientRect();
      uchop = { x: u.left + u.width / 2 - r.left, y: u.top + u.height / 2 - r.top };
      duch = karta.cloneNode(true);
      duch.className = 'so-karta so-duch';
      duch.style.width = r.width + 'px';
      document.body.appendChild(duch);
      karta.classList.add('so-tahana');
    }
    duch.style.left = (e.clientX - uchop.x) + 'px';
    duch.style.top = (e.clientY - uchop.y) + 'px';
    var pod = document.elementFromPoint(e.clientX, e.clientY);
    var ciel = pod && pod.closest('.so-karta');
    if (ciel && ciel !== karta && zoznam.contains(ciel)) {
      var za = karta.compareDocumentPosition(ciel) & Node.DOCUMENT_POSITION_FOLLOWING;
      zoznam.insertBefore(karta, za ? ciel.nextElementSibling : ciel);
    }
    if (e.clientY < 60) { window.scrollBy(0, -15); } else if (e.clientY > window.innerHeight - 60) { window.scrollBy(0, 15); }
  }
  function koniec() {
    document.removeEventListener('pointermove', pohyb);
    document.removeEventListener('pointerup', koniec);
    document.removeEventListener('pointercancel', koniec);
    if (duch) { duch.remove(); duch = null; }
    if (karta) { karta.classList.remove('so-tahana'); karta = null; }
    if (poradie() !== povodne) { forma.elements.poradie.value = poradie(); forma.submit(); }
  }
  zoznam.addEventListener('pointerdown', function (e) {
    var k = e.target.closest('.so-karta');
    if (!k || e.button !== 0 || e.target.closest('button, a, input, label') || (e.pointerType !== 'mouse' && !e.target.closest('.rm-uchop'))) { return; }
    e.preventDefault();
    karta = k; od = { x: e.clientX, y: e.clientY }; povodne = poradie();
    document.addEventListener('pointermove', pohyb);
    document.addEventListener('pointerup', koniec);
    document.addEventListener('pointercancel', koniec);
  });

  var pridat = document.querySelector('[data-pridat-obrazky]');
  var pole = pridat.querySelector('input[type=file]');
  var zona = pridat.querySelector('label');
  function nahraj(subory) {
    var zle = 0, i = 0;
    zona.classList.add('so-nahrava');
    (function dalsi() {
      if (i >= subory.length) {
        // chybné súbory (nie obrázok, priveľký) sa oznámia, ostatné už sú uložené
        if (zle) { window.alert(pridat.getAttribute('data-chyba')); }
        window.history.replaceState(null, '', pridat.getAttribute('action') + '&cast=obrazky#obrazky');
        window.location.reload();
        return;
      }
      var f = new FormData(pridat);
      f.delete('subory[]');
      f.delete('raz');
      f.append('subory[]', subory[i++]);
      f.append('auto', '1');
      fetch(pridat.getAttribute('action'), { method: 'POST', body: f, credentials: 'same-origin' })
        .then(function (r) { return r.json(); })
        .then(function (o) { if (!o.ok) { zle++; } }, function () { zle++; })
        .then(dalsi);
    }());
  }
  pole.addEventListener('change', function () { if (pole.files.length) { nahraj(pole.files); } });
  ['dragover', 'drop'].forEach(function (ev) {
    zona.addEventListener(ev, function (e) {
      e.preventDefault();
      if (ev === 'drop' && e.dataTransfer.files.length) { nahraj(e.dataTransfer.files); }
    });
  });
}());
