<?php
declare(strict_types=1);

namespace Hsh\Pouzivatelia;

use Hsh\Jadro\Db;

/** Prevod šesťmiestneho kódu z aplikácie na krok TOTP pre citlivé akcie (čerstvosť a jednorazovosť overí procedúra). */
final class Cerstve2fa
{
    public static function krok(int $id, string $kod): ?int
    {
        $kod = \preg_replace('/\s+/', '', $kod) ?? '';
        if (\preg_match('/^[0-9]{6}$/', $kod) !== 1) {
            return null;
        }
        $profil = Db::vola('sp_pouzivatelia_vyber_podla_id', [$id, $id])[0] ?? null;
        if (!\is_array($profil) || (int)$profil['dvojfaktor_zapnuty'] !== 1) {
            return null;
        }
        $riadok = Db::vola('sp_pouzivatelia_vyber_podla_mena', [(string)$profil['prihlasovacie_meno']])[0] ?? null;
        if (!\is_array($riadok) || (int)$riadok['id'] !== $id) {
            return null;
        }
        $tajomstvo = Dvojfaktor::desifruj($riadok['dvojfaktor_tajomstvo'] !== null ? (string)$riadok['dvojfaktor_tajomstvo'] : null);
        return $tajomstvo === null ? null : Dvojfaktor::najdiKrok($tajomstvo, $kod);
    }
}