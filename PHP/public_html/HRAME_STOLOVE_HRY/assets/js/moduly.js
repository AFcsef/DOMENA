// Presúvanie modulov: myšou za celú kartu, prstom za bodky. Na mieste vloženia sa vopred uvoľní medzera.
// Bez JavaScriptu sa moduly presúvajú cez 
(function () {
    'use strict';
    var blok = document.querySelector('[data-rozlozenie]');
    if (!blok) { return; }
    var forma = blok.querySelector('[data-presun-form]');
    var karta = null, duch = null, popis = null, cil = null, start = null, uchop = null, medzera = null;
    var pas = blok.querySelector('.rm-stlpce');

    function stlpecOd(prvok) { var s = prvok.closest('[data-host]'); return s ? s.getAttribute('data-host') : null; }

    // nasledujúci modul v tej istej skupine (pred / za / súčasť); '*' znamená na koniec
    function dalsi(cielova) {
        var vsetky = [].filter.call(cielova.closest('[data-host]').querySelectorAll('[data-modul]'), function (k) {
            return k !== karta && k.getAttribute('data-zobrazenie') === cielova.getAttribute('data-zobrazenie');
        });
        var n = vsetky[vsetky.indexOf(cielova) + 1];
        return n ? n.getAttribute('data-modul') : '*';
    }

    // čo sa stane po pustení na danom mieste; null = sem sa pustiť nedá
    function navrh(x, y) {
        var pod = document.elementFromPoint(x, y);
        if (!pod || !blok.contains(pod)) { return null; }
        if (pod.closest('.rm-medzera')) { return cil; } // nad medzerou platí to, čo ju otvorilo
        var ja = karta.getAttribute('data-modul');
        var nova = pod.closest('[data-cil="zalozka"]');
        if (nova) { return { prvok: nova, trieda: 'rm-nad', popis: nova.getAttribute('data-t'), zobrazenie: 'zalozka', hostitel: '', pred: '*' }; }
        var stlpecPrvok = pod.closest('[data-host]');
        if (!stlpecPrvok) { return null; }
        var stlpec = stlpecPrvok.getAttribute('data-host');
        if (stlpec === ja) { return null; }
        var nadpis = stlpecPrvok.querySelector('[data-cil="stlpec"]');
        var zalozkaPred = { prvok: nadpis, trieda: 'rm-nad', popis: nadpis.getAttribute('data-t'), zobrazenie: 'zalozka', hostitel: '', pred: stlpec };
        var k = pod.closest('[data-modul]');
        // modul, na ktorom sú iné moduly, sa nevnára: dá sa presunúť len celá jeho záložka
        var maDalsie = stlpecOd(karta) === ja && karta.closest('[data-host]').querySelectorAll('[data-modul]').length > 1;
        if (pod.closest('[data-cil="stlpec"]') || maDalsie) { return zalozkaPred; }
        if (!k) {
            // prázdne miesto pod poslednou kartou = na koniec záložky; medzi kartami sa nič nemení
            var posledny = stlpecPrvok.querySelector('ul').lastElementChild;
            if (stlpecOd(karta) === stlpec || (posledny && y < posledny.getBoundingClientRect().bottom)) { return cil; }
            var hlavna = stlpecPrvok.querySelector('[data-modul="' + stlpec + '"]');
            return { prvok: hlavna, trieda: 'rm-koniec', popis: hlavna.getAttribute('data-t-sucast'), zobrazenie: 'sucast', hostitel: stlpec, pred: '*' };
        }
        var r = k.getBoundingClientRect();
        var cast = (y - r.top) / r.height;
        var zaklad = { prvok: k, hostitel: stlpec };
        function vysledok(trieda, kluc, zobrazenie, pred) {
            zaklad.trieda = trieda; zaklad.popis = k.getAttribute(kluc); zaklad.zobrazenie = zobrazenie; zaklad.pred = pred;
            return zaklad;
        }
        if (k.getAttribute('data-modul') === stlpec) {
            if (cast < 0.3) { return vysledok('rm-hore', 'data-t-pred', 'pred', '*'); }
            if (cast > 0.7) {
                var prvy = stlpecPrvok.querySelector('[data-zobrazenie="za"]');
                return vysledok('rm-dole', 'data-t-za', 'za', prvy && prvy !== karta ? prvy.getAttribute('data-modul') : '*');
            }
            return vysledok('rm-nad', 'data-t-sucast', 'sucast', '*');
        }
        var z = k.getAttribute('data-zobrazenie');
        return cast < 0.5 ? vysledok('rm-hore', 'data-t-pred', z, k.getAttribute('data-modul')) : vysledok('rm-dole', 'data-t-za', z, dalsi(k));
    }

    function oznac(novy) {
        if (cil) { cil.prvok.classList.remove(cil.trieda); }
        cil = novy;
        if (cil) { cil.prvok.classList.add(cil.trieda); }
        popis.textContent = cil ? cil.popis : '';
        umiestni();
    }

    // medzera veľkosti ťahaného modulu na mieste, kam sa vloží; bez cieľa ostáva na pôvodnom mieste
    function umiestni() {
        if (!medzera) { return; }
        if (!cil) { karta.parentNode.insertBefore(medzera, karta); return; }
        if (cil.prvok.matches('[data-cil="zalozka"]')) { cil.prvok.appendChild(medzera); return; }
        if (cil.prvok.matches('h3')) { medzera.remove(); return; }
        if (cil.trieda === 'rm-hore') { cil.prvok.parentNode.insertBefore(medzera, cil.prvok); } else if (cil.trieda === 'rm-dole') {
            cil.prvok.parentNode.insertBefore(medzera, cil.prvok.nextSibling);
        } else { cil.prvok.parentNode.appendChild(medzera); }
    }

    function koniec() {
        if (duch) {
            if (medzera) { medzera.remove(); medzera = null; }
            oznac(null); duch.remove(); duch = null;
        }
        if (karta) { karta.classList.remove('rm-tahana'); karta = null; }
        blok.classList.remove('rm-taha');
        document.removeEventListener('pointermove', pohyb);
        document.removeEventListener('pointerup', pustenie);
        document.removeEventListener('pointercancel', koniec);
        document.removeEventListener('keydown', klaves);
    }

    function zacni() {
        duch = document.createElement('div');
        duch.className = 'rm-duch';
        var riadok = duch.appendChild(document.createElement('div'));
        var bodky = riadok.appendChild(karta.querySelector('.rm-uchop').cloneNode(true));
        riadok.appendChild(karta.querySelector(':scope > .ikona').cloneNode(true));
        riadok.appendChild(document.createElement('strong')).textContent = karta.getAttribute('data-nazov');
        popis = duch.appendChild(document.createElement('span'));
        duch.style.width = karta.offsetWidth + 'px';
        document.body.appendChild(duch);
        // kurzor ostane na úchyte (bodkách) ťahanej kópie
        var d = duch.getBoundingClientRect(), u = bodky.getBoundingClientRect();
        uchop = { x: u.left + u.width / 2 - d.left, y: u.top + u.height / 2 - d.top };
        medzera = document.createElement('li');
        medzera.className = 'rm-medzera';
        medzera.setAttribute('aria-hidden', 'true');
        medzera.style.height = karta.offsetHeight + 'px';
        karta.parentNode.insertBefore(medzera, karta);
        karta.classList.add('rm-tahana');
        blok.classList.add('rm-taha');
    }

    function pohyb(e) {
        if (!duch) {
            // obyčajné kliknutie nie je ťahanie
            if (Math.abs(e.clientX - start.x) < 5 && Math.abs(e.clientY - start.y) < 5) { return; }
            zacni();
        }
        duch.style.left = (e.clientX - uchop.x) + 'px';
        duch.style.top = (e.clientY - uchop.y) + 'px';
        oznac(navrh(e.clientX, e.clientY));
        var r = pas.getBoundingClientRect();
        if (e.clientX < r.left + 40) { pas.scrollLeft -= 15; } else if (e.clientX > r.right - 40) { pas.scrollLeft += 15; }
        if (e.clientY < 60) { window.scrollBy(0, -15); } else if (e.clientY > window.innerHeight - 60) { window.scrollBy(0, 15); }
    }

    function pustenie() {
        if (karta && cil) {
            forma.elements.modul.value = karta.getAttribute('data-modul');
            forma.elements.zobrazenie.value = cil.zobrazenie;
            forma.elements.hostitel.value = cil.hostitel;
            forma.elements.nazov.value = karta.getAttribute('data-zalozka');
            forma.elements.pred.value = cil.pred;
            forma.submit();
        }
        koniec();
    }

    function klaves(e) { if (e.key === 'Escape') { koniec(); } }

    blok.addEventListener('pointerdown', function (e) {
        if (e.button !== 0 || e.target.closest('button, a, input, summary')) { return; }
        var k = e.target.closest('[data-presun]');
        if (!k || (e.pointerType !== 'mouse' && !e.target.closest('.rm-uchop'))) { return; }
        e.preventDefault();
        karta = k;
        start = { x: e.clientX, y: e.clientY };
        document.addEventListener('pointermove', pohyb);
        document.addEventListener('pointerup', pustenie);
        document.addEventListener('pointercancel', koniec);
        document.addEventListener('keydown', klaves);
    });
}());
