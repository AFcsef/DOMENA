// Polia hesla: zobrazenie (oko), náhodné heslo a odfajkávanie pravidiel. Heslo vzniká len v prehliadači, nikam sa neposiela ani neukladá.
(function () {
  'use strict';
  // bez ľahko zameniteľných znakov (0 O o 1 l I); 24 znakov zo 65 je asi 144 bitov
  var ZNAKY = 'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnpqrstuvwxyz23456789!?#%+-=*@';
  var DRUHY = { male: /\p{Ll}/u, velke: /\p{Lu}/u, cislica: /\p{Nd}/u, znak: /[^\p{L}\p{N}\s]/u };
  var DLZKA = 24;

  function nahodneHeslo() {
    var h;
    do { h = nahodneZnaky(); } while (!Object.keys(DRUHY).every(function (k) { return DRUHY[k].test(h); }));
    return h;
  }
  function nahodneZnaky() {
    var hranica = 256 - (256 % ZNAKY.length); // zvyšok sa zahodí, aby mal každý znak rovnakú šancu
    var vysledok = '';
    var bajty = new Uint8Array(64);
    while (vysledok.length < DLZKA) {
      window.crypto.getRandomValues(bajty);
      for (var i = 0; i < bajty.length && vysledok.length < DLZKA; i++) {
        if (bajty[i] < hranica) {
          vysledok += ZNAKY.charAt(bajty[i] % ZNAKY.length);
        }
      }
    }
    return vysledok;
  }

  function zobraz(pole, ano) {
    pole.type = ano ? 'text' : 'password';
    var oko = pole.parentNode.querySelector('[data-ukaz]');
    if (oko) {
      var popis = oko.getAttribute(ano ? 'data-skryt' : 'data-zobrazit');
      oko.setAttribute('aria-pressed', ano ? 'true' : 'false');
      oko.setAttribute('aria-label', popis);
      oko.setAttribute('title', popis);
      oko.setAttribute('data-vysvetlenie', oko.getAttribute(ano ? 'data-skryt-v' : 'data-zobrazit-v'));
    }
  }
  function polia(koren) {
    return Array.prototype.slice.call(koren.querySelectorAll('.heslo-obal input'));
  }

  // odfajkávanie pravidiel pri písaní (rozhoduje vždy server)
  function skontroluj(cast) {
    var nove = cast.querySelectorAll('input[data-heslo]');
    var h = nove[0].value;
    var znaky = Array.from(h);
    var menoPole = cast.closest('form').querySelector('input[name="meno"]');
    var zakazane = [cast.getAttribute('data-meno'), cast.getAttribute('data-email'), menoPole && menoPole.value]
      .filter(Boolean).map(function (x) { return x.trim().toLowerCase(); });
    var splnene = {
      dlzka: znaky.length >= Number(cast.getAttribute('data-min')),
      meno: h !== '' && zakazane.indexOf(h.toLowerCase()) === -1,
      opakovanie: znaky.some(function (z) { return z !== znaky[0]; }),
      zhoda: h !== '' && h === nove[1].value
    };
    Object.keys(DRUHY).forEach(function (k) { splnene[k] = DRUHY[k].test(h); });
    var sila = ['dlzka', 'male', 'velke', 'cislica', 'znak'].filter(function (k) { return splnene[k]; }).length;
    var pas = cast.querySelector('.sila');
    pas.classList.toggle('plna', sila === 5);
    Array.prototype.forEach.call(pas.children, function (s, i) { s.classList.toggle('zap', i < sila); });
    cast.querySelectorAll('[data-pravidlo]').forEach(function (li) {
      li.classList.toggle('splnene', splnene[li.getAttribute('data-pravidlo')]);
    });
  }

  var mozeGenerovat = !!(window.crypto && window.crypto.getRandomValues);
  document.querySelectorAll('.heslo-obal [data-len-js]').forEach(function (t) {
    t.hidden = t.hasAttribute('data-generuj') && !mozeGenerovat;
  });
  document.addEventListener('click', function (e) {
    var oko = e.target.closest('[data-ukaz]');
    if (oko) {
      var pole = oko.parentNode.querySelector('input');
      zobraz(pole, pole.type === 'password');
      return;
    }
    var generuj = e.target.closest('[data-generuj]');
    if (generuj) {
      var cast = generuj.closest('[data-hesla]');
      var heslo = nahodneHeslo();
      cast.querySelectorAll('input[data-heslo]').forEach(function (p) { p.value = heslo; zobraz(p, true); });
      cast.querySelector('[data-napoveda]').hidden = false;
      skontroluj(cast);
    }
  });
  document.addEventListener('input', function (e) {
    var cast = e.target.closest('[data-hesla]');
    if (cast) { skontroluj(cast); }
  });
  // pred odoslaním späť na typ password, aby si ho prehliadač nezapamätal ako obyčajný text
  document.addEventListener('submit', function (e) {
    polia(e.target).forEach(function (p) { zobraz(p, false); });
  });
  document.addEventListener('reset', function (e) {
    var form = e.target;
    window.setTimeout(function () {
      polia(form).forEach(function (p) { zobraz(p, false); });
      form.querySelectorAll('[data-napoveda]').forEach(function (n) { n.hidden = true; });
      form.querySelectorAll('[data-hesla]').forEach(skontroluj);
    }, 0);
  });
}());