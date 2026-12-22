<?php
declare(strict_types=1);

namespace Hsh\Pouzivatelia;

/** Hashovanie a overovanie hesiel (Argon2id, začiatočné parametre podľa OWASP; po zmeraní na hostingu zvýšiť). */
final class Heslo
{
    private const PARAMETRE = ['memory_cost' => 19456, 'time_cost' => 2, 'threads' => 1];

    public static function hashuj(string $heslo): string
    {
        return \password_hash($heslo, PASSWORD_ARGON2ID, self::PARAMETRE);
    }

    public static function over(string $heslo, string $hash): bool
    {
        return \password_verify($heslo, $hash);
    }

    /**
     * Pravidlá pre nové heslo (NIST SP 800-63B: dĺžka je dôležitejšia ako zložitosť, bez nútených znakov).
     * Vráti text problému alebo null, ak je heslo prijateľné.
     */
    public static function skontroluj(string $heslo, string $meno = '', string $email = ''): ?string
    {
        $dlzka = \mb_strlen($heslo);
        if ($dlzka < 14) {
            return 'Heslo má mať aspoň 14 znakov. Najlepšie je dlhá veta.';
        }
        if ($dlzka > 200) {
            return 'Heslo môže mať najviac 200 znakov.';
        }
        if (\trim($heslo) === '') {
            return 'Heslo nesmie obsahovať len medzery.';
        }
        $male = \mb_strtolower($heslo);
        if (($meno !== '' && $male === \mb_strtolower($meno)) || ($email !== '' && $male === \mb_strtolower($email))) {
            return 'Heslo nesmie byť rovnaké ako prihlasovacie meno alebo e-mail.';
        }
        if (\preg_match('/^(.)\1+$/u', $heslo) === 1) {
            return 'Heslo je príliš jednoduché.';
        }
        $caste = ['passwordpassword', 'password123456', '12345678901234', 'qwertyuiopasdf', 'heslo12345678', 'hesloheslohesloheslo', '1234567890123456'];
        if (\in_array($male, $caste, true)) {
            return 'Toto heslo je príliš časté. Zvoľte iné.';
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
