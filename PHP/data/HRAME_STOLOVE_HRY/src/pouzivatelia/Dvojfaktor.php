<?php
declare(strict_types=1);

namespace Hsh\Pouzivatelia;

use Hsh\Jadro\Konfiguracia;

/**
 * Dvojfaktorové overenie TOTP podľa RFC 6238 (SHA-1, 30 s, 6 číslic), vlastná implementácia bez knižnice.
 * Tajomstvo sa v databáze ukladá šifrované (libsodium secretbox), kľúč je v konfigurácii mimo DB.
 */
final class Dvojfaktor
{
    private const KROK = 30;
    private const OKNO = 1;

    public static function over(string $tajomstvoBase32, string $kod, ?int $cas = null): bool
    {
        return self::najdiKrok($tajomstvoBase32, $kod, $cas) !== null;
    }

    /** Číslo 30-sekundového kroku, ktorému kód zodpovedá (alebo null). Krok sa potom ukladá proti opakovanému použitiu. */
    public static function najdiKrok(string $tajomstvoBase32, string $kod, ?int $cas = null): ?int
    {
        if (\preg_match('/^[0-9]{6}$/', $kod) !== 1) {
            return null;
        }
        $kluc = self::base32Dekoduj($tajomstvoBase32);
        if ($kluc === '') {
            return null;
        }
        $krok = \intdiv($cas ?? \time(), self::KROK);
        $najdeny = null;
        for ($posun = -self::OKNO; $posun <= self::OKNO; $posun++) {
            // porovnávame všetky kroky, aby čas nezávisel od výsledku
            if (\hash_equals(self::kod($kluc, $krok + $posun), $kod)) {
                $najdeny = $krok + $posun;
            }
        }
        return $najdeny;
    }

    public static function kod(string $kluc, int $krok): string
    {
        $hmac = \hash_hmac('sha1', \pack('J', $krok), $kluc, true);
        $o = \ord($hmac[19]) & 0x0F;
        $cislo = ((\ord($hmac[$o]) & 0x7F) << 24) | (\ord($hmac[$o + 1]) << 16) | (\ord($hmac[$o + 2]) << 8) | \ord($hmac[$o + 3]);
        return \str_pad((string)($cislo % 1000000), 6, '0', STR_PAD_LEFT);
    }

    public static function base32Dekoduj(string $s): string
    {
        $s = \strtoupper(\preg_replace('/[\s=-]/', '', $s) ?? '');
        if ($s === '' || \preg_match('/^[A-Z2-7]+$/', $s) !== 1) {
            return '';
        }
        $abeceda = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567';
        $bity = '';
        foreach (\str_split($s) as $z) {
            $bity .= \str_pad(\decbin((int)\strpos($abeceda, $z)), 5, '0', STR_PAD_LEFT);
        }
        $vystup = '';
        foreach (\str_split($bity, 8) as $bajt) {
            if (\strlen($bajt) === 8) {
                $vystup .= \chr((int)\bindec($bajt));
            }
        }
        return $vystup;
    }

    /** Nové náhodné tajomstvo (20 bajtov = 160 bitov) v kódovaní Base32 pre overovaciu aplikáciu. */
    public static function noveTajomstvo(): string
    {
        return self::base32Koduj(\random_bytes(20));
    }

    public static function base32Koduj(string $data): string
    {
        $abeceda = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567';
        $bity = '';
        foreach (\str_split($data) as $z) {
            $bity .= \str_pad(\decbin(\ord($z)), 8, '0', STR_PAD_LEFT);
        }
        $vystup = '';
        foreach (\str_split($bity, 5) as $blok) {
            $vystup .= $abeceda[(int)\bindec(\str_pad($blok, 5, '0', STR_PAD_RIGHT))];
        }
        return $vystup;
    }

    /** Tajomstvo v skupinách po štyri znaky na ručné prepísanie do aplikácie. */
    public static function formatuj(string $tajomstvo): string
    {
        return \trim(\chunk_split($tajomstvo, 4, ' '));
    }

    /** Adresa otpauth:// (neskôr sa z nej urobí QR kód). */
    public static function uri(string $meno, string $tajomstvo): string
    {
        $vydavatel = 'Hrame stolove hry';
        return 'otpauth://totp/' . \rawurlencode($vydavatel . ':' . $meno)
            . '?secret=' . $tajomstvo . '&issuer=' . \rawurlencode($vydavatel) . '&algorithm=SHA1&digits=6&period=30';
    }

    /**
     * Desať záložných kódov (každý 10 znakov z abecedy a-z2-7, teda 50 bitov), zobrazujú sa ako xxxxx-xxxxx.
     * @return list<string>
     */
    public static function zalozneKody(int $pocet = 10): array
    {
        $kody = [];
        while (\count($kody) < $pocet) {
            $kod = \strtolower(\substr(self::base32Koduj(\random_bytes(7)), 0, 10));
            $kody[$kod] = \substr($kod, 0, 5) . '-' . \substr($kod, 5);
        }
        return \array_values($kody);
    }

    /** Normalizuje zadaný záložný kód (veľkosť písmen, pomlčky, medzery). Null ak nemá správny tvar. */
    public static function normalizujZalozny(string $kod): ?string
    {
        $k = \strtolower(\preg_replace('/[\s-]+/', '', $kod) ?? '');
        return \preg_match('/^[a-z2-7]{10}$/', $k) === 1 ? $k : null;
    }

    /** HMAC hash záložného kódu (kódy sú náhodné s vysokou entropiou, preto stačí HMAC s kľúčom mimo DB). */
    public static function hashZalozneho(string $normalizovanyKod): string
    {
        $kluc = \base64_decode((string)Konfiguracia::daj('kluce.hmac'), true);
        if ($kluc === false || \strlen($kluc) < 32) {
            throw new \RuntimeException('Neplatny HMAC kluc');
        }
        return \hash_hmac('sha256', 'zalozny|' . $normalizovanyKod, $kluc);
    }
    public static function zasifruj(string $tajomstvo): string
    {
        $nonce = \random_bytes(SODIUM_CRYPTO_SECRETBOX_NONCEBYTES);
        return \base64_encode($nonce . \sodium_crypto_secretbox($tajomstvo, $nonce, self::kluc()));
    }

    /** Vráti tajomstvo, alebo null pri poškodených dátach. */
    public static function desifruj(?string $ulozene): ?string
    {
        if ($ulozene === null || $ulozene === '') {
            return null;
        }
        $raw = \base64_decode($ulozene, true);
        if ($raw === false || \strlen($raw) <= SODIUM_CRYPTO_SECRETBOX_NONCEBYTES) {
            return null;
        }
        $nonce = \substr($raw, 0, SODIUM_CRYPTO_SECRETBOX_NONCEBYTES);
        $vysl = \sodium_crypto_secretbox_open(\substr($raw, SODIUM_CRYPTO_SECRETBOX_NONCEBYTES), $nonce, self::kluc());
        return $vysl === false ? null : $vysl;
    }

    private static function kluc(): string
    {
        $k = \base64_decode((string)Konfiguracia::daj('kluce.sifrovanie'), true);
        if ($k === false || \strlen($k) !== SODIUM_CRYPTO_SECRETBOX_KEYBYTES) {
            throw new \RuntimeException('Neplatny sifrovaci kluc');
        }
        return $k;
    }
}
