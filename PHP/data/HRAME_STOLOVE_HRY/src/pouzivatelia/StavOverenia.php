<?php
declare(strict_types=1);

namespace Hsh\Pouzivatelia;

use Hsh\Jadro\Db;

/** Vyžaduje niektorá rola používateľa 2FA, ktoré ešte nemá? (Práva stráži databáza, toto riadi len výzvu a presmerovanie.) */
final class StavOverenia
{
    /** @var array<int,array{chyba:bool,ziadane:bool,spravca:bool}> */
    private static array $stav = [];

    /** @return array{chyba:bool,ziadane:bool,spravca:bool} chyba = rola 2FA vyžaduje a nie je zapnuté */
    public static function nacitaj(int $id): array
    {
        if (!isset(self::$stav[$id])) {
            $p = Db::vola('sp_pouzivatelia_vyber_podla_id', [$id, $id])[0] ?? [];
            $bez2fa = (int)($p['dvojfaktor_zapnuty'] ?? 0) === 0;
            self::$stav[$id] = [
                'chyba'   => $bez2fa && ($p['vyzadovane_overenie'] ?? '') === 'aplikacia',
                'ziadane' => $bez2fa && (int)($p['dvojfaktor_ziadany'] ?? 0) === 1,
                'spravca' => (int)($p['je_admin'] ?? 0) === 1,
            ];
        }
        return self::$stav[$id];
    }

    /** Správca bez 2FA sa dostane len na jeho nastavenie a odhlásenie. */
    public static function zablokovany(int $id): bool
    {
        $s = self::nacitaj($id);
        return $s['chyba'] && $s['spravca'];
    }

    /** Názvy vlastných rolí, ktoré čakajú na zapnutie 2FA. */
    public static function cakajuceRoly(int $id): string
    {
        $nazvy = [];
        foreach (Db::vola('sp_pouzivatelia_role_zoznam', [$id, $id]) as $r) {
            if ((int)$r['obmedzena'] === 1) {
                $nazvy[] = (string)$r['nazov'];
            }
        }
        return \implode(', ', $nazvy);
    }

    /** Po zapnutí 2FA v tejto požiadavke. */
    public static function zabudni(): void
    {
        self::$stav = [];
    }
}
