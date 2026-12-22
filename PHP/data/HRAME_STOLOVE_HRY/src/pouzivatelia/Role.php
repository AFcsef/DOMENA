<?php
declare(strict_types=1);

namespace Hsh\Pouzivatelia;

use Hsh\Jadro\Db;

/** Číselník rolí a matica práv (len volania procedúr; oprávnenia a pravidlá stráži databáza). */
final class Role
{
    private const CHYBY = [
        'PRISTUP_ZAMIETNUTY' => 'jadro.chyba.bez_opravnenia_sprava',
        'NEPLATNA_HODNOTA' => 'role.chyba_neplatne',
        'ROLA_EXISTUJE' => 'role.chyba_existuje',
        'ROLA_NEEXISTUJE' => 'role.chyba_neexistuje',
        'ROLA_CHRANENA' => 'role.chyba_chranena',
        'ROLA_POUZITA' => 'role.chyba_pouzita',
        'KONFLIKT_ZMENY' => 'role.chyba_konflikt',
        'DVOJFAKTOR_POTREBNY' => 'role.chyba_2fa_potrebne',
        'OVERENIE_2FA' => 'nastavenie_2fa.chyba_kod',
        'SEBA_ZAMKNUTIE' => 'role.chyba_seba_zamknutie',
        'VLASTNA_ZMENA' => 'detail.chyba_vlastna',
        'POSLEDNY_SPRAVCA' => 'detail.chyba_posledny_spravca',
        'PRIRADENIE_NEEXISTUJE' => 'detail.chyba_priradenie',
        'UZ_PRIRADENA' => 'detail.chyba_priradenie',
        'ROLA_NEAKTIVNA' => 'detail.chyba_rola_neaktivna',
        'POUZIVATEL_NEEXISTUJE' => 'detail.chyba_pouzivatel',
    ];

    /** Kľúč textu chyby pre kód z procedúry; neznámy kód = všeobecná chyba servera. */
    public static function chybaKluc(string $kod): string
    {
        return self::CHYBY[$kod] ?? 'jadro.chyba.server_sprava';
    }

    /** @return array<string,mixed>|null */
    public static function najdi(int $idKonajuci, int $idRole): ?array
    {
        foreach (Db::vola('sp_role_zoznam', [$idKonajuci]) as $r) {
            if ((int)$r['id'] === $idRole) {
                return $r;
            }
        }
        return null;
    }
}