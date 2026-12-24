<?php
declare(strict_types=1);

namespace Hsh\Pouzivatelia;

use Hsh\Jadro\Db;
use Hsh\Jadro\DbChyba;
use Hsh\Jadro\Konfiguracia;
use Hsh\Jadro\Relacia;

/**
 * Postup prihlásenia. Navonok vždy len všeobecný výsledok: zle meno, zle heslo, zamknutie
 * aj neaktívny účet vyzerajú rovnako.
 */
final class Prihlasenie
{
    public const OK = 'ok';
    public const DVOJFAKTOR = 'dvojfaktor';
    public const ZLYHALO = 'zlyhalo';
    public const LIMIT = 'limit';

    private const LIMIT_IP = 20;
    private const OKNO_MINUT = 15;
    private const MAX_HESLO = 1024;

    private static bool $nastavit2fa = false;

    public static function hashIp(string $ip): string
    {
        return \hash_hmac('sha256', $ip, self::hmacKluc());
    }

    public static function hashMena(string $meno): string
    {
        return \hash_hmac('sha256', \mb_strtolower(\trim($meno)), self::hmacKluc());
    }

    /** Priveľa neúspešných pokusov z jednej adresy (prihlásenie aj registrácia majú spoločné počítadlo). */
    public static function prekrocenyLimit(string $ip): bool
    {
        return (int)(Db::vola('sp_prihlasovacie_pokusy_pocet_ip', [self::hashIp($ip), self::OKNO_MINUT])[0]['pokusov'] ?? 0) >= self::LIMIT_IP;
    }

    /** Zapíše neúspešný pokus bez účtu (napr. neplatná pozvánka). */
    public static function zaznamenajPokus(string $ip, string $meno): void
    {
        self::zaznamZlyhanie(null, self::hashIp($ip), self::hashMena($meno));
    }

    /** Zapíše neúspešný pokus prihláseného používateľa (zlé heslo alebo kód pri zmene účtu); po piatich sa účet zamkne. */
    public static function zaznamenajZlyhanie(int $id, string $meno, string $ip): void
    {
        self::zaznamZlyhanie($id, self::hashIp($ip), self::hashMena($meno));
    }

    public static function spracuj(string $meno, string $heslo, string $ip, bool $zostat = false, string $userAgent = ''): string
    {
        $meno = \trim($meno);
        $ip_h = self::hashIp($ip);
        $meno_h = self::hashMena($meno);

        if (self::prekrocenyLimit($ip)) {
            return self::LIMIT;
        }

        $platnyVstup = \mb_strlen($meno) >= 3 && \mb_strlen($meno) <= 190 && $heslo !== '' && \strlen($heslo) <= self::MAX_HESLO;
        $riadok = $platnyVstup ? (Db::vola('sp_pouzivatelia_vyber_podla_mena', [$meno])[0] ?? null) : null;

        // overenie hesla sa vykoná vždy (aj pre neexistujúce meno), aby čas odpovede nič neprezradil
        $hash = \is_array($riadok) ? (string)$riadok['heslo_hash'] : Heslo::fiktivnyHash();
        $heslo_ok = $platnyVstup && Heslo::over($heslo, $hash) && \is_array($riadok);

        if (!\is_array($riadok)) {
            self::zaznamZlyhanie(null, $ip_h, $meno_h);
            return self::ZLYHALO;
        }
        $id = (int)$riadok['id'];
        $zamknute = $riadok['zamknuty_do'] !== null && \strtotime((string)$riadok['zamknuty_do']) > \time();
        if ($zamknute || (int)$riadok['aktivny'] !== 1) {
            return self::ZLYHALO; // zamknutý účet počítadlo ďalej nezvyšuje
        }
        if (!$heslo_ok) {
            self::zaznamZlyhanie($id, $ip_h, $meno_h);
            return self::ZLYHALO;
        }
        if ($riadok['email_overeny_o'] === null) {
            return self::ZLYHALO; // pravidlo A: neoverený e-mail = rovnaká všeobecná odpoveď, bez prihlásenia
        }
        if ((int)$riadok['dvojfaktor_zapnuty'] === 1) {
            if (ZapamatanieZariadenia::jePlatne($id)) {
                return self::dokonci($id, $ip_h, $meno_h, $zostat, $userAgent); // zapamätané zariadenie: kód sa nepýta
            }
            Relacia::nastavCakanie2fa($id, (string)$riadok['prihlasovacie_meno'], $zostat);
            return self::DVOJFAKTOR;
        }
        return self::dokonci($id, $ip_h, $meno_h, $zostat, $userAgent);
    }

    /** Druhý krok: overenie TOTP kódu. */
    public static function overDvojfaktor(string $kod, string $ip, bool $zapamataj = false, string $userAgent = ''): string
    {
        $cakanie = Relacia::cakanie2fa();
        if ($cakanie === null) {
            return self::ZLYHALO;
        }
        $ip_h = self::hashIp($ip);
        $meno_h = self::hashMena($cakanie['meno']);

        if (self::prekrocenyLimit($ip)) {
            return self::LIMIT;
        }
        $riadok = Db::vola('sp_pouzivatelia_vyber_podla_mena', [$cakanie['meno']])[0] ?? null;
        if (!\is_array($riadok) || (int)$riadok['id'] !== $cakanie['id'] || (int)$riadok['aktivny'] !== 1
            || ($riadok['zamknuty_do'] !== null && \strtotime((string)$riadok['zamknuty_do']) > \time())) {
            Relacia::zrusCakanie2fa();
            return self::ZLYHALO;
        }
        $overene = false;
        if (\preg_match('/^[0-9]{6}$/', $kod) === 1) {
            $tajomstvo = Dvojfaktor::desifruj($riadok['dvojfaktor_tajomstvo'] !== null ? (string)$riadok['dvojfaktor_tajomstvo'] : null);
            $krok = $tajomstvo === null ? null : Dvojfaktor::najdiKrok($tajomstvo, $kod);
            // krok sa uloží atómovo; rovnaký alebo starší krok (opakovaný kód) sa odmietne
            $overene = $krok !== null && (int)(Db::volaOut('sp_pouzivatelia_totp_krok', [$cakanie['id'], $krok])[0] ?? 0) === 1;
        } else {
            // záložný kód (jednorazový)
            $normalizovany = Dvojfaktor::normalizujZalozny($kod);
            $overene = $normalizovany !== null
                && (int)(Db::volaOut('sp_dvojfaktor_zalozny_kod_pouzi', [$cakanie['id'], Dvojfaktor::hashZalozneho($normalizovany)])[0] ?? 0) === 1;
        }
        if (!$overene) {
            self::zaznamZlyhanie($cakanie['id'], $ip_h, $meno_h);
            return self::ZLYHALO;
        }
        if ($zapamataj) {
            ZapamatanieZariadenia::zapamataj($cakanie['id'], $userAgent);
        }
        return self::dokonci($cakanie['id'], $ip_h, $meno_h, $cakanie['zostat'], $userAgent);
    }

    private static function dokonci(int $id, string $ip_h, string $meno_h, bool $zostat = false, string $userAgent = ''): string
    {
        // predchádzajúce prihlásenie sa prečíta pred jeho prepísaním (zobrazí sa na úvode ako ochrana pred cudzím prihlásením)
        $profil = Db::vola('sp_pouzivatelia_vyber_podla_id', [$id, $id])[0] ?? [];
        $predchadzajuce = $profil['posledne_prihlasenie'] ?? null;
        Db::vola('sp_pouzivatelia_prihlasenie_ok', [$id, $ip_h, $meno_h]);
        Relacia::prihlas($id);
        $_SESSION['predchadzajuce_prihlasenie'] = \is_string($predchadzajuce) ? $predchadzajuce : null;
        Prihlasenia::zaznamenaj($id, $userAgent, $zostat);
        if (\count(Prihlasenia::zoznam($id)) > 1) {
            $_SESSION['hlas_inde'] = true;
        }
        $s = StavOverenia::nacitaj($id);
        self::$nastavit2fa = $s['chyba'] || $s['ziadane'];
        return self::OK;
    }

    /** Kam po prihlásení: komu 2FA vyžaduje rola alebo si ho zvolil pri registrácii a ešte ho nemá, ide najprv na jeho nastavenie. */
    public static function ciel(): string
    {
        return self::$nastavit2fa ? '/HRAME_STOLOVE_HRY/nastavenie_2fa.php' : '/HRAME_STOLOVE_HRY/index.php';
    }

    private static function zaznamZlyhanie(?int $id, string $ip_h, string $meno_h): void
    {
        try {
            Db::vola('sp_pouzivatelia_prihlasenie_zlyhalo', [$id, $ip_h, $meno_h]);
        } catch (DbChyba) {
            // zlyhanie zápisu nesmie prezradiť nič navyše
        }
    }

    private static function hmacKluc(): string
    {
        $k = \base64_decode((string)Konfiguracia::daj('kluce.hmac'), true);
        if ($k === false || \strlen($k) < 32) {
            throw new \RuntimeException('Neplatny HMAC kluc');
        }
        return $k;
    }
}
