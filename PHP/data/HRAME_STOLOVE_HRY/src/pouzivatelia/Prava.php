<?php
declare(strict_types=1);

namespace Hsh\Pouzivatelia;

use Hsh\Jadro\Db;

/** Práva prihláseného používateľa sa pri každej požiadavke načítajú z databázy (nič sa nekešuje v relácii). */
final class Prava
{
    /** @return list<string> */
    public static function moje(int $id): array
    {
        $kody = [];
        foreach (Db::vola('sp_pouzivatelia_efektivne_prava', [$id, $id]) as $r) {
            $kody[] = (string)$r['kod'];
        }
        return $kody;
    }
}
