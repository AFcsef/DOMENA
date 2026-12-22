<?php
declare(strict_types=1);

namespace Hsh\Jadro;

/**
 * Texty webu z databázovej tabuľky `texty` (štandard: žiadne texty v kóde).
 *
 * - Načítavajú sa po skupinách podľa prvej časti kľúča (napr. `prihlasenie.`), lenivo, jedným volaním procedúry na skupinu.
 * - `text()` vracia obyčajný text (na titulok, e-mail), `t()` vracia text escapovaný pre HTML.
 * - Zástupné symboly {meno} sa dosádzajú až po escapovaní hodnoty parametra; nepoznané symboly sa odstránia.
 * - Chýbajúci kľúč alebo nedostupná databáza: použije sa vstavaná záložná veta len pre kritické texty, inak prázdny text a záznam do logu.
 */
final class Texty
{
    private const JAZYK = 'sk';

    /** Záložné vety pre prípad, že databáza texty nevráti (len kritické). */
    private const ZALOHA = [
        'jadro.web.nazov' => 'Hráme stolové hry',
        'jadro.chyba.server_nadpis' => 'Nastala chyba',
        'jadro.chyba.server_sprava' => 'Požiadavku sa nepodarilo spracovať. Skúste to neskôr.',
        'jadro.chyba.csrf' => 'Požiadavku sa nepodarilo overiť. Skúste to znova.',
        'jadro.chyba.prilis_pokusov' => 'Príliš veľa pokusov. Skúste to neskôr.',
        'prihlasenie.chyba_vseobecna' => 'Prihlásenie sa nepodarilo. Skontrolujte údaje a skúste to znova.',
    ];

    /** @var array<string,string> kľúč => text */
    private static array $hodnoty = [];
    /** @var array<string,true> načítané skupiny (predpony) */
    private static array $nacitane = [];

    /** Obyčajný text s dosadenými symbolmi (neescapovaný). */
    public static function text(string $kluc, array $parametre = []): string
    {
        self::zabezpec($kluc);
        $text = self::$hodnoty[$kluc] ?? self::ZALOHA[$kluc] ?? null;
        if ($text === null) {
            \error_log('Chyba text: ' . $kluc);
            return '';
        }
        return self::dosad($text, $parametre);
    }

    /** Text escapovaný pre HTML; hodnoty parametrov sa escapujú pred dosadením. */
    public static function t(string $kluc, array $parametre = []): string
    {
        $escapovane = [];
        foreach ($parametre as $nazov => $hodnota) {
            $escapovane[(string)$nazov] = Sablona::e(\is_scalar($hodnota) || $hodnota === null ? $hodnota : '');
        }
        $text = self::$hodnoty[$kluc] ?? null;
        if ($text === null) {
            self::zabezpec($kluc);
            $text = self::$hodnoty[$kluc] ?? self::ZALOHA[$kluc] ?? null;
            if ($text === null) {
                \error_log('Chyba text: ' . $kluc);
                return '';
            }
        }
        return self::dosad(Sablona::e($text), $escapovane);
    }

    /** Len na testy: zabudne načítané texty. */
    public static function zabudni(): void
    {
        self::$hodnoty = [];
        self::$nacitane = [];
    }

    private static function zabezpec(string $kluc): void
    {
        $bodka = \strpos($kluc, '.');
        if ($bodka === false) {
            return;
        }
        $predpona = \substr($kluc, 0, $bodka + 1);
        if (isset(self::$nacitane[$predpona])) {
            return;
        }
        self::$nacitane[$predpona] = true; // aj pri chybe sa to nepokúša znova na tej istej požiadavke
        try {
            foreach (Db::vola('sp_texty_nacitaj', [self::JAZYK, $predpona]) as $r) {
                self::$hodnoty[(string)$r['kluc']] = (string)$r['text'];
            }
        } catch (\Throwable $e) {
            \error_log('Texty: načítanie zlyhalo (' . $predpona . ')');
        }
    }

    /** @param array<string,string> $parametre */
    private static function dosad(string $text, array $parametre): string
    {
        if (!\str_contains($text, '{')) {
            return $text;
        }
        return (string)\preg_replace_callback('/\{([a-z_]{1,30})\}/', static fn(array $m): string => (string)($parametre[$m[1]] ?? ''), $text);
    }
}
