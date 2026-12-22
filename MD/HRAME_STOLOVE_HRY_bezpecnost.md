<!-- Aktualizované: 21. 12. 2026, 23:55 · PC: AFCSEF-PC -->
# HRAME_STOLOVE_HRY – bezpečnostné opatrenia: porovnanie so štandardmi

> Len návrh. Nič sa nezavádza; každé opatrenie schváli Martin samostatne. Bez hesiel.

## Zdroje (stav k 21. 12. 2026)
| Zdroj | Verzia / dátum | Overené |
|---|---|---|
| [OWASP ASVS](https://owasp.org/www-project-application-security-verification-standard/) | 5.0.0, vydané 30. 5. 2025 (plánované 5.0.1) | vyhľadaním, cieľ úroveň 2 |
| [OWASP Top 10](https://owasp.org/Top10/2025/0x00_2025-Introduction/) | edícia 2025 (nové: A03 Software Supply Chain Failures, A10 Mishandling of Exceptional Conditions; A01 Broken Access Control stále prvé, Injection teraz piate, A09 Logging & Alerting Failures) | vyhľadaním; poradie ostatných kategórií nepotvrdené |
| [NIST SP 800-63B-4](https://pages.nist.gov/800-63-4/sp800-63b/passwords) | Rev. 4, finálna 31. 7. 2025 | vyhľadaním; presné „SHALL/SHOULD" pri dĺžke hesla overiť v primárnom texte |
| [OWASP Password Storage Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Password_Storage_Cheat_Sheet.html) | aktuálne minimum Argon2id: 19 MiB pamäte, 2 iterácie, paralelizmus 1 | vyhľadaním (úryvok), pred nasadením overiť na živej stránke |
| OWASP Cheat Sheets: Authentication, Session Management, CSRF, XSS Prevention, SQL Injection Prevention, MFA, Forgot Password, CSP | bez čísla verzie (priebežne aktualizované) | **nevyhľadané v tejto relácii, odporúčania sú z pamäte, pred zavedením overiť** |
| GDPR (nariadenie EÚ 2016/679) | platné znenie | **nevyhľadané, z pamäte; zvážiť konzultáciu** |

## Medzery (máme: áno / čiastočne / nie)
| # | Opatrenie | Máme | Odporúčanie | Priorita |
|---|---|---|---|---|
| 1 | Ukladanie hesiel (OWASP PSC) | čiastočne (plán: Argon2id alebo bcrypt) | Argon2id s parametrami aspoň 19 MiB / 2 / 1 (ak to PHP na hostingu podporuje, inak bcrypt); `password_needs_rehash` pri prihlásení | vysoká |
| 2 | Pravidlá hesiel (NIST 800-63B-4) | nie | minimálna dĺžka (15 pri hesle ako jedinom faktore, 8 s MFA – overiť), povoliť aspoň 64 znakov, žiadne povinné kombinácie znakov, povoliť vkladanie zo schránky, kontrola proti uniknutým heslám (k-anonymita) | vysoká |
| 3 | 2FA TOTP (RFC 6238) | čiastočne (TOTP + záložné kódy, tajomstvo šifrované) | zamedziť opätovnému použitiu kódu, limit pokusov (máme), záložné kódy uložiť ako hash, kľúč na šifrovanie mimo DB | vysoká |
| 4 | Ochrana proti hádaniu hesla | áno (zamknutie, limit z IP) | pozor na zámer „zamknutie cudzieho účtu"; CAPTCHA neskôr | stredná |
| 5 | Relácie | čiastočne (cookies, `session_regenerate_id`) | časový limit nečinnosti a celkový, zničenie relácie pri odhlásení, nová relácia po 2FA, prefix `__Host-`, odhlásenie všetkých relácií po zmene hesla | vysoká |
| 6 | CSRF | áno (tokeny, SameSite) | kontrola `Origin`/`Referer` navyše | stredná |
| 7 | XSS a CSP | čiastočne (escapovanie, CSP v pláne) | prísne CSP bez `unsafe-inline` (nonce), žiadne inline skripty | vysoká |
| 8 | SQL injection | áno (procedúry, PDO) | v procedúrach nepoužívať dynamický SQL zo vstupu; aplikačný účet len EXECUTE | vysoká |
| 9 | Zabudnuté heslo | čiastočne (rieši sa neskôr) | náhodný token (aspoň 128 bitov), v DB hash, krátka platnosť, jednorazový, rovnaká odpoveď bez ohľadu na existenciu účtu, po zmene zrušiť relácie | vysoká |
| 10 | HTTPS, HSTS, hlavičky | plán áno, na serveri neoverené | nasadiť v `.htaccess`/PHP a testovať po každom nahratí; neskôr preload | vysoká |
| 11 | Riadenie prístupu (OWASP A01) | čiastočne (model práv) | predvolene zakázať, kontrola práva na každej stránke a v každej akcii na serveri, nikdy podľa skrytých polí; test ID zámeny | vysoká |
| 12 | Záznamy a upozornenia (A09) | čiastočne (`prihlasovacie_pokusy`, história pozvánok) | audit zmien rolí a práv, logy mimo `public_html`, upozornenie pri opakovaných zamknutiach | stredná |
| 13 | Chybové stavy (A10) | čiastočne (všeobecné hlášky) | pri chybe vždy zamietnuť (fail closed), žiadne výpisy chýb používateľovi, `display_errors` vypnuté | vysoká |
| 14 | Dodávateľský reťazec (A03) | čiastočne (bez frameworkov) | ak sa pridá knižnica (TOTP, QR), pevná verzia, kontrola kontrolného súčtu, minimum závislostí | stredná |
| 15 | Odosielanie emailov | čiastočne (SPF/DKIM sú otvorený bod) | zapnúť SPF, DKIM a DMARC; limit odosielania pozvánok | stredná |
| 16 | Zálohy a oddelenie účtov | čiastočne | samostatný DB účet pre aplikáciu (len EXECUTE) a pre správu; pravidelné zálohy mimo servera | stredná |
| 17 | GDPR | nie | zásady ochrany osobných údajov, minimalizácia, doba uchovania (IP hash 30 dní máme), postup na výmaz a export údajov (deaktivácia nestačí, treba anonymizáciu), pozvaní bez účtu: lehota na zmazanie; IP sa aj ako hash môže považovať za osobný údaj | stredná |
| 18 | `security.txt`, `robots`, skrytie verzií | nie | jednoduché, neskôr | nízka |

## Poradie návrhu (odporúčanie)
1. (1, 2, 5, 13) základ prihlásenia, hneď pri písaní PHP.
2. (7, 10, 11) hlavičky, CSP, kontrola práv.
3. (3, 9) 2FA a zabudnuté heslo pri tabuľkách `zalozne_kody` a `overovacie_tokeny`.
4. (12, 15, 16, 17) po spustení.
