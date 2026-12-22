<?php
declare(strict_types=1);

namespace Hsh\Pouzivatelia;

use Hsh\Jadro\Db;
use Hsh\Jadro\Texty;

/** Hashovanie a overovanie hesiel (Argon2id, začiatočné parametre podľa OWASP; po zmeraní na hostingu zvýšiť). */
final class Heslo
{
    private const MIN_DLZKA = 15; // spodná hranica podľa NIST; nastavenie v databáze ju môže len zvýšiť
    public const MAX_DLZKA = 200;
    private const PARAMETRE = ['memory_cost' => 19456, 'time_cost' => 2, 'threads' => 1];

    /** @var array{min:int,uniky:bool}|null */
    private static ?array $politika = null;

    /** Pravidlá hesla z nastavení webu (jedno načítanie na požiadavku). @return array{min:int,uniky:bool} */
    private static function politika(): array
    {
        if (self::$politika === null) {
            $r = Db::vola('sp_heslo_politika')[0] ?? [];
            self::$politika = [
                'min' => \max(self::MIN_DLZKA, (int)($r['min_dlzka'] ?? 0)),
                'uniky' => (int)($r['kontrola_unikov'] ?? 1) === 1,
            ];
        }
        return self::$politika;
    }

    public static function minDlzka(): int
    {
        return self::politika()['min'];
    }

    /** Rovnaké znaky zapísané rôzne (napr. š z iného zariadenia) dajú rovnaké heslo: Unicode NFC podľa NIST SP 800-63B-4. Na hostingu treba rozšírenie intl. */
    private static function normalizuj(string $heslo): string
    {
        if (!\class_exists(\Normalizer::class) || \preg_match('/[^\x00-\x7F]/', $heslo) !== 1) {
            return $heslo;
        }
        $n = \Normalizer::normalize($heslo, \Normalizer::FORM_C);
        return \is_string($n) ? $n : $heslo;
    }

    public static function hashuj(string $heslo): string
    {
        return \password_hash(self::normalizuj($heslo), PASSWORD_ARGON2ID, self::PARAMETRE);
    }

    public static function over(string $heslo, string $hash): bool
    {
        return \password_verify(self::normalizuj($heslo), $hash);
    }

    /**
     * Pravidlá pre nové heslo (NIST SP 800-63B: dĺžka je dôležitejšia ako zložitosť, bez nútených znakov).
     * Vráti text problému alebo null, ak je heslo prijateľné.
     */
    public static function skontroluj(string $heslo, string $meno = '', string $email = ''): ?string
    {
        $dlzka = \mb_strlen($heslo);
        if ($dlzka < self::minDlzka()) {
            return Texty::text('heslo.chyba_kratke', ['min' => self::minDlzka()]);
        }
        if ($dlzka > self::MAX_DLZKA) {
            return Texty::text('heslo.chyba_dlhe');
        }
        if (\trim($heslo) === '') {
            return Texty::text('heslo.chyba_medzery');
        }
        $male = \mb_strtolower($heslo);
        if (($meno !== '' && $male === \mb_strtolower($meno)) || ($email !== '' && $male === \mb_strtolower($email))) {
            return Texty::text('heslo.chyba_rovnake_s_menom');
        }
        if (\preg_match('/^(.)\1+$/u', $heslo) === 1) {
            return Texty::text('heslo.chyba_jednoduche');
        }
        $caste = ['passwordpassword', 'password123456', '12345678901234', 'qwertyuiopasdf', 'heslo12345678', 'hesloheslohesloheslo', '1234567890123456'];
        if (\in_array($male, $caste, true)) {
            return Texty::text('heslo.chyba_ciste');
        }
        if (self::politika()['uniky'] && UnikleHesla::obsahuje($heslo)) {
            return Texty::text('heslo.chyba_uniknute');
        }
        return null;
    }
    public static function potrebujePrehashovat(string $hash): bool
    {
        return \password_needs_rehash($hash, PASSWORD_ARGON2ID, self::PARAMETRE);
    }

    /** Hash neexistujúceho hesla s rovnakými parametrami, na vyrovnanie času pri neznámom mene. */
    public static function fiktivnyHash(): string
    {
        // uložený raz, aby sa pri neznámom mene nepočítal hash navyše (čas odpovede musí byť rovnaký)
        $subor = HSH_DATA . '/fiktivny_hash.txt';
        $hash = \is_file($subor) ? \trim((string)\file_get_contents($subor)) : '';
        if ($hash === '' || self::potrebujePrehashovat($hash)) {
            $hash = self::hashuj(\bin2hex(\random_bytes(16)));
            @\file_put_contents($subor, $hash, LOCK_EX);
        }
        return $hash;
    }
}
