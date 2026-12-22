<?php
declare(strict_types=1);

namespace Hsh\Pouzivatelia;

/**
 * Kontrola hesla v databáze unikutých hesiel (Pwned Passwords, k-anonymita).
 * Von ide len prvých 5 znakov odtlačku SHA-1; porovnanie zvyšku prebehne tu. Heslo, meno ani e-mail sa neposielajú.
 * Keď služba neodpovie, výsledok je „nenájdené“ (registrácia nesmie závisieť od cudzej služby) a udalosť sa zapíše do logu.
 */
final class UnikleHesla
{
    private const ADRESA = 'https://api.pwnedpasswords.com/range/';
    private const CAKANIE = 3; // sekundy

    public static function obsahuje(string $heslo): bool
    {
        $odtlacok = \strtoupper(\sha1($heslo));
        try {
            $odpoved = \file_get_contents(self::ADRESA . \substr($odtlacok, 0, 5), false, \stream_context_create([
                'http' => ['timeout' => self::CAKANIE, 'follow_location' => 0, 'header' => "User-Agent: password-check\r\nAdd-Padding: true\r\n"],
                'ssl' => ['verify_peer' => true, 'verify_peer_name' => true],
            ]), 0, 500000);
        } catch (\Throwable) {
            $odpoved = false;
        }
        if (!\is_string($odpoved) || $odpoved === '') {
            @\file_put_contents(HSH_DATA . '/logy/unikle_hesla.log', \gmdate('c') . " sluzba neodpovedala, kontrola preskocena\n", FILE_APPEND | LOCK_EX);
            return false;
        }
        return self::najdi($odpoved, \substr($odtlacok, 5));
    }

    /** Riadky odpovede: ZVYSOK_ODTLACKU:POCET; počet 0 je len výplň. */
    public static function najdi(string $odpoved, string $zvysok): bool
    {
        return \preg_match('/^' . \preg_quote($zvysok, '/') . ':0*[1-9][0-9]*\r?$/m', $odpoved) === 1;
    }
}
