<?php
declare(strict_types=1);

namespace Hsh\Pouzivatelia;

use Hsh\Jadro\Db;
use Hsh\Jadro\DbChyba;
use Hsh\Jadro\Posta;
use Hsh\Jadro\Texty;

/**
 * Zapnutie dvojfaktorového overenia prihláseným používateľom.
 * Tajomstvo je do potvrdenia len v relácii; do databázy sa zapíše až po správnom kóde z aplikácie
 * (jedna atomická procedúra), spolu s 10 záložnými kódmi uloženými len ako hash.
 */
final class Nastavenie2fa
{
    private const PLATNOST = 900; // 15 minút na dokončenie nastavenia
    private const MAX_POKUSOV = 5;

    /** Správca zruší 2FA inému účtu (strata telefónu aj záložných kódov). Vráti null alebo text chyby. */
    public static function zrusSpravcom(int $idSpravcu, int $idPouz, string $kod): ?string
    {
        $profil = Db::vola('sp_pouzivatelia_vyber_podla_id', [$idSpravcu, $idPouz])[0] ?? null;
        try {
            Db::zmena('sp_dvojfaktor_zrus_spravcom', [$idSpravcu, $idPouz, Cerstve2fa::krok($idSpravcu, $kod)]);
        } catch (DbChyba $e) {
            return Texty::text(match ($e->kod()) {
                'PRISTUP_ZAMIETNUTY', 'VLASTNA_ZMENA' => 'jadro.chyba.bez_opravnenia_sprava',
                'POUZIVATEL_NEEXISTUJE' => 'detail.chyba_pouzivatel',
                'DVOJFAKTOR_POTREBNY' => 'role.chyba_2fa_potrebne',
                'OVERENIE_2FA' => 'nastavenie_2fa.chyba_kod',
                default => 'jadro.chyba.server_sprava',
            });
        }
        Posta::posli((string)($profil['email'] ?? ''), Texty::text('email.dvojfaktor_zruseny.predmet'), Texty::text('email.dvojfaktor_zruseny.telo'));
        return null;
    }

    /**
     * Začne alebo obnoví nastavenie: vráti údaje na zobrazenie.
     * @return array{tajomstvo:string,formatovane:string,uri:string}
     */
    public static function zacni(string $prihlasovacieMeno): array
    {
        $n = $_SESSION['nastavenie_2fa'] ?? null;
        if (!\is_array($n) || (int)($n['do'] ?? 0) < \time() || (int)($n['pokusy'] ?? 0) >= self::MAX_POKUSOV
            || !\is_string($n['tajomstvo'] ?? null)) {
            $n = ['tajomstvo' => Dvojfaktor::noveTajomstvo(), 'pokusy' => 0, 'do' => \time() + self::PLATNOST];
            $_SESSION['nastavenie_2fa'] = $n;
        }
        $t = (string)$n['tajomstvo'];
        return ['tajomstvo' => $t, 'formatovane' => Dvojfaktor::formatuj($t), 'uri' => Dvojfaktor::uri($prihlasovacieMeno, $t)];
    }

    /**
     * Potvrdí kód z aplikácie a zapne 2FA.
     * @return array{chyba:?string,kody:list<string>}  pri úspechu chyba = null a kody = záložné kódy (zobrazia sa len raz)
     */
    public static function potvrd(int $id, string $kod): array
    {
        $n = $_SESSION['nastavenie_2fa'] ?? null;
        if (!\is_array($n) || (int)($n['do'] ?? 0) < \time() || !\is_string($n['tajomstvo'] ?? null)) {
            unset($_SESSION['nastavenie_2fa']);
            return ['chyba' => 'nastavenie_2fa.chyba_vyprsalo', 'kody' => []];
        }
        if ((int)($n['pokusy'] ?? 0) >= self::MAX_POKUSOV) {
            unset($_SESSION['nastavenie_2fa']);
            return ['chyba' => 'nastavenie_2fa.chyba_limit', 'kody' => []];
        }
        $krok = Dvojfaktor::najdiKrok((string)$n['tajomstvo'], \trim($kod));
        if ($krok === null) {
            $_SESSION['nastavenie_2fa']['pokusy'] = (int)($n['pokusy'] ?? 0) + 1;
            return ['chyba' => 'nastavenie_2fa.chyba_kod', 'kody' => []];
        }
        $kody = Dvojfaktor::zalozneKody(10);
        $hashe = [];
        foreach ($kody as $k) {
            $hashe[] = Dvojfaktor::hashZalozneho((string)Dvojfaktor::normalizujZalozny($k));
        }
        $zmena = Profil::menitTelefon($id);
        try {
            Db::zmena($zmena ? 'sp_dvojfaktor_zmen' : 'sp_dvojfaktor_zapni', [$id, Dvojfaktor::zasifruj((string)$n['tajomstvo']), $krok, \json_encode($hashe, JSON_THROW_ON_ERROR)]);
        } catch (DbChyba $e) {
            if ($e->kod() === 'DVOJFAKTOR_UZ_ZAPNUTY') {
                unset($_SESSION['nastavenie_2fa']);
                return ['chyba' => 'nastavenie_2fa.chyba_uz_zapnute', 'kody' => []];
            }
            if ($e->kod() === 'OVERENIE_2FA') {
                return ['chyba' => 'nastavenie_2fa.chyba_kod_neplatny', 'kody' => []];
            }
            return ['chyba' => 'nastavenie_2fa.chyba_zlyhalo', 'kody' => []];
        }
        unset($_SESSION['nastavenie_2fa'], $_SESSION['zmena_2fa']);
        Prihlasenia::potvrdZmenu($id);
        if ($zmena) {
            $email = (string)(Db::vola('sp_pouzivatelia_vyber_podla_id', [$id, $id])[0]['email'] ?? '');
            Posta::posli($email, Texty::text('email.dvojfaktor_zmeneny.predmet'), Texty::text('email.dvojfaktor_zmeneny.telo'));
        }
        return ['chyba' => null, 'kody' => $kody];
    }
}
