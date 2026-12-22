// Polia nového hesla: náhodné heslo a jeho zobrazenie. Heslo vzniká len v prehliadači, nikam sa neposiela ani neukladá.
(function () {
  'use strict';
  // bez ľahko zameniteľných znakov (0 O o 1 l I); 24 znakov z 56 je asi 139 bitov
  var ZNAKY = 'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnpqrstuvwxyz23456789';
  var DLZKA = 24;

  function nahodneHeslo() {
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

  document.querySelectorAll('[data-hesla]').forEach(function (cast) {
    var polia = cast.querySelectorAll('input[data-heslo]');
    var ukaz = cast.querySelector('[data-ukaz]');
    var generuj = cast.querySelector('[data-generuj]');
    var napoveda = cast.querySelector('[data-napoveda]');
    if (!window.crypto || !window.crypto.getRandomValues || !ukaz || !generuj || !napoveda) {
      return;
    }
    function zobraz(ano) {
      ukaz.checked = ano;
      polia.forEach(function (p) { p.type = ano ? 'text' : 'password'; });
    }
    cast.querySelectorAll('[data-len-js]').forEach(function (e) { e.hidden = false; });
    ukaz.addEventListener('change', function () { zobraz(ukaz.checked); });
    generuj.addEventListener('click', function () {
      var heslo = nahodneHeslo();
      polia.forEach(function (p) { p.value = heslo; });
      zobraz(true);
      napoveda.hidden = false;
    });
    // pred odoslaním späť na typ password, aby si ho prehliadač nezapamätal ako obyčajný text
    cast.closest('form').addEventListener('submit', function () { zobraz(false); });
  });
}());
