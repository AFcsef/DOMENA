// Presúvanie modulov: myšou za celú kartu, prstom za bodky. Na mieste vloženia sa vopred uvoľní medzera.
// Presuny sa robia hneď na obrazovke a uložia sa naraz tlačidlom Uložiť.
// Bez JavaScriptu sa moduly presúvajú cez „Pridať modul“ a ✕ (tie ukladajú hneď).
(function () {
    'use strict';
    var blok = document.querySelector('[data-rozlozenie]');
    if (!blok) { return; }
    var forma = blok.querySelector('[data-presun-form]');
    var karta = null, duch = null, popis = null, cil = null, start = null, uchop = null, medzera = null;
    var pas = blok.querySelector('.rm-stlpce');
    var poleNovej = blok.querySelector('.rm-nova');

    // stav rozloženia: moduly (z = zobrazenie, h = hostiteľ, n = vlastný názov záložky), poradie záložiek a prázdne záložky
    var karty = {}, stav = [], poradie = [], prazdne = {}, cislo = 0;
    var novyNazov = poleNovej.getAttribute('data-t');
    [].forEach.call(blok.querySelectorAll('[data-modul]'), function (li) {
        var kod = li.getAttribute('data-modul');
        karty[kod] = li;
        stav.push({ m: kod, z: li.getAttribute('data-zobrazenie'), h: li.getAttribute('data-hostitel'), n: li.getAttribute('data-zalozka') });
    });
    poradie = stav.filter(function (r) { return r.z === 'zalozka'; }).map(function (r) { return r.m; });
    JSON.parse(blok.getAttribute('data-prazdne')).forEach(function (p) {
        var kluc = 'p:' + (++cislo);
        prazdne[kluc] = p.nazov || '';
        poradie.splice(+p.miesto, 0, kluc);
    });
    var moze = Object.keys(karty).some(function (k) { return karty[k].hasAttribute('data-presun'); });

    function polozka(kod) { return stav.filter(function (r) { return r.m === kod; })[0]; }
    function meno(kod) { return karty[kod].getAttribute('data-nazov'); }
    function jePrazdna(kluc) { return Object.prototype.hasOwnProperty.call(prazdne, kluc); }

    // moduly jednej záložky v poradí, v akom sú pod sebou
    function skupina(kod) {
        return stav.filter(function (r) { return r.h === kod && r.z === 'pred'; }).concat([polozka(kod)])
            .concat(stav.filter(function (r) { return r.h === kod && r.z !== 'pred'; }));
    }

    // to, čo sa odošle na uloženie
    function vysledne() {
        var moduly = [], volne = [];
        poradie.forEach(function (kluc, i) {
            if (jePrazdna(kluc)) { volne.push({ i: i, n: prazdne[kluc] }); } else { moduly = moduly.concat(skupina(kluc)); }
        });
        return { m: JSON.stringify(moduly), p: JSON.stringify(volne) };
    }
    var povodne = JSON.stringify(vysledne());
    var zaloha = JSON.stringify([stav, poradie, prazdne]);
    function zmenene() { return JSON.stringify(vysledne()) !== povodne; }

    function vyradit(kluc) {
        var i = poradie.indexOf(kluc);
        if (i >= 0) { poradie.splice(i, 1); }
    }

    // presun celej záložky pred inú; '*' = na koniec
    function presunZalozku(kluc, pred) {
        if (kluc !== pred) {
            vyradit(kluc);
            var i = poradie.indexOf(pred);
            poradie.splice(i < 0 ? poradie.length : i, 0, kluc);
        }
        vykresli();
    }

    // rovnaký význam ako ukladacia procedúra: pred = kód modulu, '*' na koniec, prázdne = poradie sa nemení
    function pouzi(kod, zobrazenie, hostitel, pred) {
        var r = polozka(kod);
        r.z = zobrazenie;
        r.h = zobrazenie === 'zalozka' ? '' : hostitel;
        if (zobrazenie !== 'zalozka') {
            vyradit(kod);
            if (pred && pred !== kod) {
                stav.splice(stav.indexOf(r), 1);
                stav.splice(pred === '*' ? stav.length : stav.indexOf(polozka(pred)), 0, r);
            }
        } else if (pred && pred !== kod) {
            presunZalozku(kod, pred);
            return;
        } else if (poradie.indexOf(kod) < 0) {
            poradie.push(kod);
        }
        vykresli();
    }

    // modul obsadí prázdnu záložku: ostane na jej mieste aj s jej názvom
    function naPrazdnu(kod, kluc) {
        var r = polozka(kod);
        r.z = 'zalozka';
        r.h = '';
        r.n = prazdne[kluc];
        vyradit(kod);
        poradie[poradie.indexOf(kluc)] = kod;
        delete prazdne[kluc];
        vykresli();
    }

    function pridajZalozku() {
        var kluc = 'p:' + (++cislo);
        prazdne[kluc] = '';
        poradie.push(kluc);
        vykresli();
        var s = pas.querySelector('[data-host="' + kluc + '"]');
        s.scrollIntoView({ block: 'nearest', inline: 'nearest' });
        var u = s.querySelector('.uprava');
        if (u) { u.open = true; u.querySelector('input[name=nazov]').select(); }
    }

    // sused, kam prejdú moduly z odoberanej záložky: najbližšia obsadená vľavo, inak vpravo
    function sused(kluc) {
        var i = poradie.indexOf(kluc);
        var obsadena = function (k) { return !jePrazdna(k); };
        return poradie.slice(0, i).reverse().filter(obsadena)[0] || poradie.slice(i + 1).filter(obsadena)[0] || null;
    }

    function odobratZalozku(kluc) {
        if (jePrazdna(kluc)) {
            delete prazdne[kluc];
        } else {
            var cielova = sused(kluc);
            if (!cielova) { return; }
            // záložka s modulmi sa odoberie až po potvrdení
            var nazov = function (kod) { return polozka(kod).n || meno(kod); };
            if (!window.confirm(blok.getAttribute('data-t-potvrdit').split('{nazov}').join(nazov(kluc)).split('{ciel}').join(nazov(cielova)))) { return; }
            skupina(kluc).forEach(function (r) {
                r.z = 'sucast';
                r.h = cielova;
                stav.splice(stav.indexOf(r), 1);
                stav.push(r);
            });
        }
        vyradit(kluc);
        vykresli();
    }

    function prvok(znacka, trieda, text) {
        var p = document.createElement(znacka);
        if (trieda) { p.className = trieda; }
        if (text) { p.textContent = text; }
        return p;
    }

    // doplní názov záložky do vzoru zo servera
    function dopln(uzol, nazov) {
        [uzol].concat([].slice.call(uzol.querySelectorAll('*'))).forEach(function (p) {
            [].forEach.call(p.attributes, function (a) { if (a.value.indexOf('{nazov}') >= 0) { a.value = a.value.split('{nazov}').join(nazov); } });
            [].forEach.call(p.childNodes, function (n) { if (n.nodeType === 3 && n.nodeValue.indexOf('{nazov}') >= 0) { n.nodeValue = n.nodeValue.split('{nazov}').join(nazov); } });
        });
    }

    function upravKartu(r) {
        var li = karty[r.m];
        li.setAttribute('data-zobrazenie', r.z);
        li.setAttribute('data-hostitel', r.h);
        li.setAttribute('data-zalozka', r.n);
        [].forEach.call(li.querySelectorAll('.rm-host, .rm-sipky'), function (p) { p.remove(); });
        if (r.z !== 'zalozka') {
            li.insertBefore(prvok('span', 'stitok rm-host', blok.getAttribute('data-t-' + r.z).split('{modul}').join(meno(r.h))), li.querySelector('strong').nextSibling);
            if (li.hasAttribute('data-presun')) {
                var x = li.appendChild(prvok('span', 'rm-sipky')).appendChild(prvok('button', 'ikonove', '✕'));
                x.type = 'button';
                x.title = blok.getAttribute('data-t-vlastna');
                x.setAttribute('aria-label', x.title + ': ' + meno(r.m));
                x.addEventListener('click', function () { pouzi(r.m, 'zalozka', '', ''); });
            }
        }
        return li;
    }

    function ponukaPridat(moduly, pridaj) {
        if (!moze || !moduly.length) { return null; }
        var d = blok.querySelector('[data-vzor-pridat]').content.firstElementChild.cloneNode(true);
        moduly.forEach(function (r) {
            var t = d.appendChild(prvok('p')).appendChild(prvok('button', 'druhe'));
            t.type = 'button';
            t.appendChild(karty[r.m].querySelector(':scope > .ikona').cloneNode(true));
            t.appendChild(document.createTextNode(' ' + meno(r.m)));
            t.addEventListener('click', function () { pridaj(r.m); });
        });
        return d;
    }

    function stlpecZalozky(kluc, sDalsimi) {
        var s = blok.querySelector('[data-vzor-stlpca]').content.firstElementChild.cloneNode(true);
        var hlavny = jePrazdna(kluc) ? null : polozka(kluc);
        var vlastny = hlavny ? hlavny.n : prazdne[kluc];
        var zakladny = hlavny ? meno(kluc) : novyNazov;
        var nazov = vlastny || zakladny;
        s.setAttribute('data-host', kluc);
        s.setAttribute('data-zalozka', vlastny);
        dopln(s, nazov);
        var hlavicka = s.querySelector('.rm-hlavicka');
        if (moze && poradie.length > 1) { hlavicka.setAttribute('data-presun-zalozky', ''); } else { hlavicka.querySelector('.rm-uchop').remove(); }
        var pole = s.querySelector('input[name=nazov]'), pocet = s.querySelector('.pocitadlo');
        function prepocitaj() { pocet.textContent = pole.value.length + ' / ' + pole.getAttribute('maxlength'); }
        pole.defaultValue = nazov;
        pole.addEventListener('input', prepocitaj);
        prepocitaj();
        s.querySelector('form').addEventListener('submit', function (e) {
            e.preventDefault();
            e.stopPropagation();
            var novy = pole.value.trim();
            novy = novy === zakladny ? '' : novy;
            if (hlavny) { hlavny.n = novy; } else { prazdne[kluc] = novy; }
            vykresli();
        });
        var x = s.querySelector('[data-odobrat]');
        if (!moze) { s.querySelector('.uprava').remove(); x.remove(); }
        else if (hlavny && !sused(kluc)) {
            x.setAttribute('aria-disabled', 'true');
            x.title = blok.getAttribute('data-t-nemozno');
        } else {
            x.addEventListener('click', function () { odobratZalozku(kluc); });
        }
        var ul = s.querySelector('ul');
        if (hlavny) { skupina(kluc).forEach(function (r) { ul.appendChild(upravKartu(r)); }); }
        var volne = stav.filter(function (r) { return r.m !== kluc && r.h !== kluc && sDalsimi.indexOf(r.m) < 0; });
        var pridat = ponukaPridat(volne, function (kod) { if (hlavny) { pouzi(kod, 'sucast', kluc, '*'); } else { naPrazdnu(kod, kluc); } });
        if (pridat) { s.appendChild(pridat); }
        return s;
    }

    // „+ Nová záložka“: kliknutím vznikne prázdna záložka; pustením modulu sem dostane vlastnú
    function vykresliNovu() {
        [].slice.call(poleNovej.children).forEach(function (p) { if (!p.classList.contains('rm-medzera')) { p.remove(); } });
        var t = poleNovej.appendChild(prvok(moze ? 'button' : 'p', moze ? 'rm-nova-tlacidlo' : '', '+ ' + novyNazov));
        if (moze) {
            t.type = 'button';
            t.addEventListener('click', pridajZalozku);
            t.disabled = Object.keys(prazdne).length >= 20;
        }
    }

    function vykresli() {
        var vodorovne = pas.scrollLeft;
        var sDalsimi = stav.map(function (r) { return r.h; });
        var stlpce = poradie.map(function (kluc) { return stlpecZalozky(kluc, sDalsimi); });
        [].forEach.call(pas.querySelectorAll('.rm-stlpec'), function (s) { s.remove(); });
        stlpce.forEach(function (s) { pas.insertBefore(s, poleNovej); });
        vykresliNovu();
        pas.scrollLeft = vodorovne;
        forma.hidden = !zmenene();
    }

    var odosiela = false;
    forma.addEventListener('submit', function () {
        var v = vysledne();
        forma.elements.rozlozenie.value = v.m;
        forma.elements.prazdne.value = v.p;
        odosiela = true;
    });
    forma.querySelector('[data-zrusit]').addEventListener('click', function () {
        var z = JSON.parse(zaloha);
        stav = z[0];
        poradie = z[1];
        prazdne = z[2];
        vykresli();
    });
    window.addEventListener('beforeunload', function (e) {
        if (!odosiela && zmenene()) { e.preventDefault(); e.returnValue = ''; }
    });
    vykresli();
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
        var sInymi = stlpecOd(karta) === ja && karta.closest('[data-host]').querySelectorAll('[data-modul]').length > 1;
        if (jePrazdna(stlpec)) {
            return sInymi ? null : { prvok: stlpecPrvok, trieda: 'rm-nad', popis: nadpis.textContent, zobrazenie: 'zalozka', hostitel: '', pred: '', prazdna: stlpec };
        }
        var zalozkaPred = { prvok: nadpis, trieda: 'rm-nad', popis: nadpis.getAttribute('data-t'), zobrazenie: 'zalozka', hostitel: '', pred: stlpec };
        var k = pod.closest('[data-modul]');
        // modul, na ktorom sú iné moduly, sa nevnára: dá sa presunúť len celá jeho záložka
        if (pod.closest('[data-cil="stlpec"]') || sInymi) { return zalozkaPred; }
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
        if (cil.prazdna) { cil.prvok.querySelector('ul').appendChild(medzera); return; }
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
        var kod = karta && karta.getAttribute('data-modul'), c = cil;
        koniec();
        if (kod && c && c.prazdna) { naPrazdnu(kod, c.prazdna); } else if (kod && c) { pouzi(kod, c.zobrazenie, c.hostitel, c.pred); }
    }

    function klaves(e) { if (e.key === 'Escape') { koniec(); } }

    // presúvanie celých záložiek doľava a doprava: myšou za nadpis, prstom za bodky; poradie platí aj na hlavnej stránke
    function tahajZalozku(e, hlavicka) {
        var stlpec = hlavicka.closest('[data-host]');
        var x0 = e.clientX, y0 = e.clientY, kopia = null, miesto = null, posun = 0, posunY = 0;
        var povodneZa = stlpec.nextElementSibling;
        function zaMiestom() {
            var n = miesto.nextElementSibling;
            while (n && n === stlpec) { n = n.nextElementSibling; }
            return n;
        }
        function hybaj(ev) {
            if (!kopia) {
                if (Math.abs(ev.clientX - x0) < 5 && Math.abs(ev.clientY - y0) < 5) { return; }
                var r = stlpec.getBoundingClientRect();
                posun = x0 - r.left; posunY = y0 - r.top;
                // pod kurzorom ide celá záložka aj s modulmi
                kopia = stlpec.cloneNode(true);
                kopia.className = 'rm-stlpec rm-duch';
                kopia.removeAttribute('data-host');
                kopia.setAttribute('aria-hidden', 'true');
                kopia.style.width = r.width + 'px';
                kopia.style.height = r.height + 'px';
                blok.appendChild(kopia);
                miesto = document.createElement('div');
                miesto.className = 'rm-medzera-zalozky';
                miesto.setAttribute('aria-hidden', 'true');
                miesto.style.flex = '0 0 ' + r.width + 'px';
                miesto.style.minHeight = r.height + 'px';
                pas.insertBefore(miesto, stlpec);
                stlpec.classList.add('rm-tahana');
                blok.classList.add('rm-taha');
            }
            kopia.style.left = (ev.clientX - posun) + 'px';
            kopia.style.top = (ev.clientY - posunY) + 'px';
            var okraje = pas.getBoundingClientRect();
            if (ev.clientX < okraje.left + 40) { pas.scrollLeft -= 15; } else if (ev.clientX > okraje.right - 40) { pas.scrollLeft += 15; }
            var pod = document.elementFromPoint(ev.clientX, ev.clientY);
            if (!pod || !pas.contains(pod)) { return; }
            if (pod.closest('.rm-nova')) { pas.insertBefore(miesto, pas.querySelector('.rm-nova')); return; }
            var cielovy = pod.closest('[data-host]');
            if (!cielovy) { return; }
            var c = cielovy.getBoundingClientRect();
            pas.insertBefore(miesto, ev.clientX < c.left + c.width / 2 ? cielovy : cielovy.nextElementSibling);
        }
        function uprac() {
            if (kopia) { kopia.remove(); miesto.remove(); stlpec.classList.remove('rm-tahana'); blok.classList.remove('rm-taha'); }
            document.removeEventListener('pointermove', hybaj);
            document.removeEventListener('pointerup', pustit);
            document.removeEventListener('pointercancel', uprac);
            document.removeEventListener('keydown', zrus);
            kopia = null;
        }
        function pustit() {
            var presun = kopia && zaMiestom() !== povodneZa, za = presun ? zaMiestom() : null;
            uprac();
            if (presun) { presunZalozku(stlpec.getAttribute('data-host'), za && za.hasAttribute('data-host') ? za.getAttribute('data-host') : '*'); }
        }
        function zrus(ev) { if (ev.key === 'Escape') { uprac(); } }
        document.addEventListener('pointermove', hybaj);
        document.addEventListener('pointerup', pustit);
        document.addEventListener('pointercancel', uprac);
        document.addEventListener('keydown', zrus);
    }

    blok.addEventListener('pointerdown', function (e) {
        var hlavicka = e.target.closest('[data-presun-zalozky]');
        if (hlavicka && e.button === 0 && !e.target.closest('details, button, a, input') && (e.pointerType === 'mouse' || e.target.closest('.rm-uchop'))) {
            e.preventDefault();
            tahajZalozku(e, hlavicka);
            return;
        }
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
