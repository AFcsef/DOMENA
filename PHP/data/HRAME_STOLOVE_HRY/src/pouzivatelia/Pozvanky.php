<?php
declare(strict_types=1);

namespace Hsh\Pouzivatelia;

use Hsh\Jadro\Db;
use Hsh\Jadro\DbChyba;
use Hsh\Jadro\Posta;
use Hsh\Jadro\Texty;

/** Pozvánky na registráciu. Oprávnenia, limit a nahradenie starej pozvánky stráži databáza. */
final class Pozvanky
{
    private const CHYBY = [
        'PRISTUP_ZAMIETNUTY' => 'jadro.chyba.bez_opravnenia_sprava',
        'NEPLATNA_HODNOTA' => 'role.chyba_neplatne',
        'NEPLATNY_EMAIL' => 'pozvanky.chyba_email',
        'NEPLATNY_TEXT' => 'pozvanky.chyba_text',
        'ODKAZ_V_TEXTE' => 'pozvanky.chyba_odkaz',
        'EMAIL_EXISTUJE' => 'pozvanky.chyba_email_existuje',
        'POZVANKA_NEMOZNA' => 'pozvanky.chyba_nemozna',
        'LIMIT_POZVANOK' => 'pozvanky.chyba_limit',
        'POZVANKA_NEAKTIVNA' => 'pozvanky.chyba_neaktivna',
    ];

    public static function chybaKluc(string $kod): string
    {
        return self::CHYBY[$kod] ?? 'jadro.chyba.server_sprava';
    }

    /**
     * Vlastný úvod pozvánky: len obyčajný text bez riadiacich znakov. Prázdny alebo nezmenený = null (predvolený).
     * Nikam sa neukladá; ide len do odosielaného e-mailu.
     */
    public static function vlastnyUvod(string $uvod, string $predvoleny): ?string
    {
        $uvod = \trim(\str_replace(["\r\n", "\r"], "\n", $uvod));
        if ($uvod === '' || $uvod === $predvoleny) {
            return null;
        }
        if (!\mb_check_encoding($uvod, 'UTF-8') || \mb_strlen($uvod) > 1000 || \preg_match('/[^\P{C}\n\t]/u', $uvod) !== 0) {
            throw new DbChyba('NEPLATNY_TEXT');
        }
        if (self::obsahujeOdkaz($uvod)) {
            throw new DbChyba('ODKAZ_V_TEXTE');
        }
        return $uvod;
    }

    /**
     * Jediný odkaz v pozvánke je registračný v pevnej časti. Vo vlastnom úvode sa odmietne všetko, z čoho
     * poštový program spraví odkaz: adresa so schémou, www, doména, e-mailová adresa aj IP adresa.
     */
    public static function obsahujeOdkaz(string $text): bool
    {
        // bodky z iných abecied, ktoré programy berú ako bodku v adrese
        $text = \strtr($text, ['。' => '.', '．' => '.', '｡' => '.', '․' => '.']);
        return \preg_match(
            '~://'
            . '|(?<![\p{L}\d])www\.'
            . '|(?<![\p{L}\d])(?:mailto|tel|sms|data|javascript|file|ftp|https?):\S'
            . '|[\p{L}\d-]\.(?:\p{L}{2,}|xn--[a-z\d-]+)(?![\p{L}\d])'
            . '|(?<![\d.])(?:\d{1,3}\.){3}\d{1,3}(?!\.?\d)~iu',
            $text
        ) !== 0;
    }

    /** Vytvorí pozvánku a až po jej uložení pošle e-mail s odkazom. V databáze ostáva len hash tokenu. */
    public static function posli(int $idKonajuci, string $email, string $meno, string $uvod = ''): void
    {
        // text sa overí ešte pred vytvorením pozvánky
        $predvoleny = Texty::text('email.pozvanka.uvod');
        $vlastny = self::vlastnyUvod($uvod, $predvoleny);
        if (\strlen($email) > 190 || \filter_var($email, FILTER_VALIDATE_EMAIL) === false) {
            throw new DbChyba('NEPLATNY_EMAIL');
        }
        if (\mb_strlen($meno) > 80) {
            throw new DbChyba('NEPLATNA_HODNOTA');
        }
        $token = Overenie::nahodnyToken();
        $idPozvanky = (int)(Db::zmena('sp_pozvanky_vytvor', [$idKonajuci, $email, $meno === '' ? null : $meno, Overenie::hashTokenu($token)])[0] ?? 0);
        $dni = '';
        foreach (Db::vola('sp_pozvanky_zoznam', [$idKonajuci, 1, 20]) as $r) {
            if ((int)$r['id'] === $idPozvanky) {
                $dni = (string)\round((\strtotime((string)$r['platne_do']) - \strtotime((string)$r['vytvorene'])) / 86400);
            }
        }
        // odkaz je v pevnej časti, úpravou úvodu sa nedá odstrániť
        $pevne = Texty::text('email.pozvanka.telo', ['odkaz' => Posta::odkaz('registracia.php', $token), 'dni' => $dni]);
        Posta::posli(
            \strtolower($email),
            Texty::text('email.pozvanka.predmet'),
            ($vlastny ?? $predvoleny) . "\n\n" . $pevne,
            $vlastny === null ? null : "[vlastny uvod pozvanky sa nezapisuje]\n\n" . $pevne
        );
    }
}
