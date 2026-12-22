<?php
declare(strict_types=1);

namespace Hsh\Pouzivatelia;

use Hsh\Jadro\Db;
use Hsh\Jadro\DbChyba;

/**
 * Zapnutie dvojfaktorového overenia prihláseným používateľom.
 * Tajomstvo je do potvrdenia len v relácii; do databázy sa zapíše až po správnom kóde z aplikácie
 * (jedna atomická procedúra), spolu s 10 záložnými kódmi uloženými len ako hash.
 */
final class Nastavenie2fa
{
    private const PLATNOST = 900; // 15 minút na dokončenie nastavenia
    private const MAX_POKUSOV = 5;

    /**
     * Začne alebo obnoví nastavenie: vráti údaje na zobrazenie.
     * @return array{tajomstvo:string,formatovane:string,uri:string}
     */
    public static function zacni(string $prihlasovacieMeno): array
    {
        $n = $_SESSION['nastavenie_2fa'] ?? null;
        if (!\is_array($n) || (int)($n['do'] ?? 0) < \time() || (int)($n['pokusy'] ?? 0) >= self::MAX_POKUSOV
            || !\is_string($n['tajomstvo'] ?? null)) {
            $n = ['tajomstvo' => Dvojfaktor::noveTajomstvo(), 'pokusy' => 0, 'do' => \time() + self::PLATNOST];
            $_SESSION['nastavenie_2fa'] = $n;
        }
        $t = (string)$n['tajomstvo'];
        return ['tajomstvo' => $t, 'formatovane' => Dvojfaktor::formatuj($t), 'uri' => Dvojfaktor::uri($prihlasovacieMeno, $t)];
    }

    /**
     * Potvrdí kód z aplikácie a zapne 2FA.
     * @return array{chyba:?string,kody:list<string>}  pri úspechu chyba = null a kody = záložné kódy (zobrazia sa len raz)
     */
    public static function potvrd(int $id, string $kod): array
    {
        $n = $_SESSION['nastavenie_2fa'] ?? null;
        if (!\is_array($n) || (int)($n['do'] ?? 0) < \time() || !\is_string($n['tajomstvo'] ?? null)) {
            unset($_SESSION['nastavenie_2fa']);
            return ['chyba' => 'Nastavenie vypršalo. Začnite znova.', 'kody' => []];
        }
        if ((int)($n['pokusy'] ?? 0) >= self::MAX_POKUSOV) {
            unset($_SESSION['nastavenie_2fa']);
            return ['chyba' => 'Príliš veľa nesprávnych kódov. Začnite znova (vygeneruje sa nové tajomstvo).', 'kody' => []];
        }
        $krok = Dvojfaktor::najdiKrok((string)$n['tajomstvo'], \trim($kod));
        if ($krok === null) {
            $_SESSION['nastavenie_2fa']['pokusy'] = (int)($n['pokusy'] ?? 0) + 1;
            return ['chyba' => 'Kód nie je správny. Skontrolujte čas v telefóne a skúste nový kód.', 'kody' => []];
        }
        $kody = Dvojfaktor::zalozneKody(10);
        $hashe = [];
        foreach ($kody as $k) {
            $hashe[] = Dvojfaktor::hashZalozneho((string)Dvojfaktor::normalizujZalozny($k));
        }
        try {
            Db::vola('sp_dvojfaktor_zapni', [$id, Dvojfaktor::zasifruj((string)$n['tajomstvo']), $krok, \json_encode($hashe, JSON_THROW_ON_ERROR)]);
        } catch (DbChyba $e) {
            if ($e->kod() === 'DVOJFAKTOR_UZ_ZAPNUTY') {
                unset($_SESSION['nastavenie_2fa']);
                return ['chyba' => 'Dvojfaktorové overenie je už zapnuté.', 'kody' => []];
            }
            if ($e->kod() === 'OVERENIE_2FA') {
                return ['chyba' => 'Kód už nie je platný. Zadajte nový kód z aplikácie.', 'kody' => []];
            }
            return ['chyba' => 'Zapnutie sa nepodarilo. Skúste to znova.', 'kody' => []];
        }
        unset($_SESSION['nastavenie_2fa']);
        return ['chyba' => null, 'kody' => $kody];
    }
}
