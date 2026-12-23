<?php
declare(strict_types=1);

namespace Hsh\Pouzivatelia;

use Hsh\Jadro\Db;
use Hsh\Jadro\Relacia;

/**
 * Simulácia roly: správca vidí web ako zvolená rola. Stav je len v relácii (odhlásenie ho zruší)
 * a databáze ho ohlasuje Db pri pripojení; práva tým vie iba ubrať.
 */
final class Simulacia
{
    /** @return array{kto:int,rola:int,nazov:string}|null */
    public static function aktualna(): ?array
    {
        $s = $_SESSION['simulacia'] ?? null;
        if (!\is_array($s) || !isset($s['kto'], $s['rola'], $s['nazov']) || (int)$s['kto'] !== Relacia::id()) {
            return null;
        }
        return ['kto' => (int)$s['kto'], 'rola' => (int)$s['rola'], 'nazov' => (string)$s['nazov']];
    }

    /** Zapne simuláciu; oprávnenie overí databáza. Vráti, či simulovaná rola vidí zoznam rolí. */
    public static function zacni(int $id, int $rola): bool
    {
        $r = Db::zmena('sp_simulacia_zacni', [$id, $rola])[0] ?? null;
        if (!\is_array($r)) {
            throw new \RuntimeException('Simulacia bez vysledku');
        }
        $_SESSION['simulacia'] = ['kto' => $id, 'rola' => (int)$r['id'], 'nazov' => (string)$r['nazov']];
        return (int)$r['vidi_roly'] === 1;
    }

    /** Ukončenie je dovolené vždy. */
    public static function ukonci(): void
    {
        $s = self::aktualna();
        unset($_SESSION['simulacia']);
        if ($s !== null) {
            Db::zmena('sp_simulacia_ukonci', [$s['kto'], $s['rola']]);
        }
    }

    public static function smie(int $id): bool
    {
        return (int)(Db::vola('sp_simulacia_smie', [$id])[0]['smie'] ?? 0) === 1;
    }
}
