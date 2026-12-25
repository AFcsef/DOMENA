// Presúvanie modulov myšou aj prstom (za bodky). Bez JavaScriptu fungujú šípky.
(function () {
    'use strict';
    var blok = document.querySelector('[data-rozlozenie]');
    if (!blok) { return; }
    var forma = blok.querySelector('[data-presun-form]');
    var karta = null, duch = null, cil = null;

    // kam sa dá modul pustiť: nie sám na seba a modul, na ktorom sú iné moduly, sa nevnára
    function povolene(prvok) {
        if (!prvok) { return false; }
        if (prvok.getAttribute('data-cil') === 'zalozka') { return true; }
        var stlpec = prvok.closest('[data-host]');
        var vlastny = karta.closest('[data-host]');
        if (!stlpec || stlpec.getAttribute('data-host') === karta.getAttribute('data-modul')) { return false; }
        return !(vlastny && vlastny.getAttribute('data-host') === karta.getAttribute('data-modul') && vlastny.querySelectorAll('[data-modul]').length > 1);
    }

    function oznac(novy) {
        if (cil) { cil.classList.remove('rm-nad'); }
        cil = novy;
        if (cil) { cil.classList.add('rm-nad'); }
    }

    function koniec() {
        oznac(null);
        if (duch) { duch.remove(); duch = null; }
        if (karta) { karta.classList.remove('rm-tahana'); karta = null; }
        blok.classList.remove('rm-taha');
        document.removeEventListener('pointermove', pohyb);
        document.removeEventListener('pointerup', pustenie);
        document.removeEventListener('pointercancel', koniec);
        document.removeEventListener('keydown', klaves);
    }

    function pohyb(e) {
        duch.style.left = (e.clientX - 20) + 'px';
        duch.style.top = (e.clientY - 20) + 'px';
        var pod = document.elementFromPoint(e.clientX, e.clientY);
        var prvok = pod && blok.contains(pod) ? pod.closest('[data-cil]') : null;
        oznac(povolene(prvok) ? prvok : null);
        if (e.clientY < 60) { window.scrollBy(0, -15); } else if (e.clientY > window.innerHeight - 60) { window.scrollBy(0, 15); }
    }

    function pustenie() {
        if (karta && cil) {
            var kam = cil.getAttribute('data-cil');
            var stlpec = cil.closest('[data-host]');
            forma.elements.modul.value = karta.getAttribute('data-modul');
            forma.elements.zobrazenie.value = kam;
            forma.elements.hostitel.value = kam === 'zalozka' ? '' : stlpec.getAttribute('data-host');
            forma.elements.nazov.value = karta.getAttribute('data-zalozka');
            forma.submit();
        }
        koniec();
    }

    function klaves(e) { if (e.key === 'Escape') { koniec(); } }

    blok.addEventListener('pointerdown', function (e) {
        var uchop = e.target.closest('.rm-uchop');
        var k = uchop && uchop.closest('[data-presun]');
        if (!k || e.button !== 0) { return; }
        e.preventDefault();
        karta = k;
        duch = document.createElement('div');
        duch.className = 'rm-duch';
        duch.textContent = karta.getAttribute('data-nazov');
        duch.style.left = (e.clientX - 20) + 'px';
        duch.style.top = (e.clientY - 20) + 'px';
        document.body.appendChild(duch);
        karta.classList.add('rm-tahana');
        blok.classList.add('rm-taha');
        document.addEventListener('pointermove', pohyb);
        document.addEventListener('pointerup', pustenie);
        document.addEventListener('pointercancel', koniec);
        document.addEventListener('keydown', klaves);
    });
}());
