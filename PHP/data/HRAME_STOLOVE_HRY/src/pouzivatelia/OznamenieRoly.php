<?php
declare(strict_types=1);

namespace Hsh\Pouzivatelia;

use Hsh\Jadro\Db;
use Hsh\Jadro\Posta;
use Hsh\Jadro\Texty;

/** E-mail o zmene roly: nová rola a platné oprávnenia po moduloch (názvy z tabuliek, bez tajomstiev). Posiela sa až po COMMIT-e zmeny. */
final class OznamenieRoly
{
    /** @return bool true, ak sa e-mail odovzdal odosielaču (alebo lokálnemu logu) */
    public static function posli(int $idKonajuci, int $idPouzivatela, string $nazovRoly): bool
    {
        try {
            $profil = Db::vola('sp_pouzivatelia_vyber_podla_id', [$idKonajuci, $idPouzivatela])[0] ?? null;
            if (!\is_array($profil) || $profil['email_overeny_o'] === null || (string)$profil['email'] === '') {
                return false;
            }
            $moduly = [];
            foreach (Db::vola('sp_pouzivatelia_efektivne_prava', [$idKonajuci, $idPouzivatela]) as $r) {
                $moduly[(string)$r['komponent_nazov']][] = (string)$r['nazov'];
            }
            $riadky = [];
            foreach ($moduly as $modul => $prava) {
                $riadky[] = '- ' . $modul . ': ' . \implode(', ', $prava);
            }
            if ($riadky === []) {
                $riadky[] = Texty::text('detail.ziadne_opravnenia');
            }
            foreach (Db::vola('sp_pouzivatelia_role_zoznam', [$idKonajuci, $idPouzivatela]) as $r) {
                if ((int)$r['obmedzena'] === 1) {
                    \array_unshift($riadky, Texty::text('profil.rola_obmedzena', ['rola' => (string)$r['nazov']]));
                }
            }
            $meno = (string)($profil['zobrazene_meno'] ?? '') !== '' ? (string)$profil['zobrazene_meno'] : (string)$profil['prihlasovacie_meno'];
            Posta::posli(
                (string)$profil['email'],
                Texty::text('email.zmena_roly.predmet'),
                Texty::text('email.zmena_roly.telo', ['meno' => $meno, 'rola' => $nazovRoly, 'opravnenia' => \implode("\n", $riadky)])
            );
            return true;
        } catch (\Throwable) {
            return false;
        }
    }
}
