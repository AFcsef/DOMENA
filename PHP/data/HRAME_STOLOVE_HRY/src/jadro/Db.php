<?php
declare(strict_types=1);

namespace Hsh\Jadro;

use PDO;

/**
 * Jediné miesto, odkiaľ PHP komunikuje s databázou. Povolené sú len uložené procedúry
 * zo zoznamov nižšie, žiadny iný SQL.
 */
final class Db
{
    /** Procedúry bez výstupných (OUT) parametrov. */
    private const POVOLENE = [
        'sp_pouzivatelia_vyber_podla_mena',
        'sp_pouzivatelia_vyber_podla_id',
        'sp_pouzivatelia_efektivne_prava',
        'sp_pouzivatelia_zoznam',
        'sp_pouzivatelia_prihlasenie_zlyhalo',
        'sp_pouzivatelia_prihlasenie_ok',
        'sp_prihlasovacie_pokusy_pocet_ip',
        'sp_pouzivatelia_relacia_platna',
        'sp_pouzivatelia_heslo_zmen',
        'sp_pouzivatelia_heslo_reset',
        'sp_dvojfaktor_zapni',
        'sp_dvojfaktor_zmen',
        'sp_dvojfaktor_zmen_over',
        'sp_dvojfaktor_zrus_spravcom',
        'sp_dvojfaktor_zalozne_kody_pocet',
        'sp_dovercive_zariadenie_pridaj',
        'sp_dovercive_zariadenia_zrus',
        'sp_prihlasenie_pridaj',
        'sp_prihlasenie_obnov',
        'sp_prihlasenie_platne',
        'sp_prihlasenie_zrus',
        'sp_prihlasenie_otlacok',
        'sp_prihlasenia_zoznam',
        'sp_prihlasenia_zrus_ostatne',
        'sp_texty_nacitaj',
        'sp_texty_zoznam',
        'sp_strankovanie_nacitaj',
        'sp_strankovanie_uloz',
        'sp_texty_pocty',
        'sp_texty_uloz',
        'sp_texty_obnov_predvoleny',
        'sp_role_zoznam',
        'sp_matica_nacitaj',
        'sp_role_pridaj',
        'sp_role_zmen',
        'sp_role_nastav_aktivna',
        'sp_role_zmaz',
        'sp_role_prava_uloz',
        'sp_pouzivatelia_role_vymen',
        'sp_pouzivatelia_role_zoznam',
        'sp_pozvanky_zoznam',
        'sp_heslo_politika',
        'sp_registracia_over',
        'sp_pozvanky_zrus',
        'sp_profil_zmen',
        'sp_dvojfaktor_vypni',
        'sp_role_overenie_nastav',
        'sp_nastavenia_zoznam', 'sp_komponenty_aktivne', 'sp_komponenty_moduly', 'sp_komponenty_nastav_aktivny', 'sp_komponenty_zalozky', 'sp_komponenty_nastav_zobrazenie', 'sp_prazdne_zalozky_zoznam', 'sp_prazdne_zalozky_nastav',
        'sp_nastavenia_zmen',
        'sp_vzhlad_nacitaj',
        'sp_bublina_nacitaj',
        'sp_simulacia_zacni',
        'sp_simulacia_ukonci',
        'sp_simulacia_smie',
        'sp_vzhlad_zmen',
        'sp_vzhlad_logo',
        'sp_vzhlad_farby_povol',
        'sp_vzhlad_osobny_nacitaj',
        'sp_vzhlad_osobny_zmen',
        'sp_pouzivatelia_email_zmen_spravca',
        'sp_zalozny_email_nacitaj',
        'sp_zalozny_email_odstran',
    ];

    /** Procedúry s výstupnými parametrami na konci: názov => počet OUT parametrov. */
    private const POVOLENE_OUT = [
        'sp_pouzivatelia_totp_krok' => 1,
        'sp_pozvanky_prijmi' => 1,
        'sp_pozvanky_vytvor' => 1,
        'sp_overovacie_tokeny_poziadaj' => 1,
        'sp_overovacie_tokeny_over' => 2,
        'sp_dvojfaktor_zalozny_kod_pouzi' => 1,
        'sp_dovercive_zariadenie_over' => 1,
        'sp_pouzivatelia_email_zmen_ziadost' => 1,
        'sp_zalozny_email_ziadost' => 1,
    ];

    private static ?PDO $pdo = null;

    /** Procedúry odoberateľných modulov: každý má vlastný zoznam v src/<modul>/procedury.php. @return array{bez:list<string>,out:array<string,int>} */
    private static function moduly(): array
    {
        static $zoznam = null;
        if ($zoznam === null) {
            $zoznam = ['bez' => [], 'out' => []];
            foreach (\glob(HSH_DATA . '/src/*/procedury.php') ?: [] as $subor) {
                $m = require $subor;
                $zoznam['bez'] = \array_merge($zoznam['bez'], $m['bez']);
                $zoznam['out'] += $m['out'];
            }
        }
        return $zoznam;
    }

    private static function pripojenie(): PDO
    {
        if (self::$pdo === null) {
            $c = Konfiguracia::daj('db');
            if (!\is_array($c)) {
                throw new \RuntimeException('Konfiguracia db');
            }
            $dsn = \sprintf('mysql:host=%s;port=%d;dbname=%s;charset=utf8mb4', $c['host'], (int)$c['port'], $c['nazov']);
            self::$pdo = new PDO($dsn, (string)$c['pouzivatel'], (string)$c['heslo'], [
                PDO::ATTR_ERRMODE            => PDO::ERRMODE_EXCEPTION,
                PDO::ATTR_EMULATE_PREPARES   => false,
                PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
            ]);
            // simulácia roly: databáza o nej musí vedieť od prvého volania (vie iba ubrať práva)
            $s = $_SESSION['simulacia'] ?? null;
            if (\is_array($s) && isset($s['kto'], $s['rola']) && ($_SESSION['id_pouzivatelia'] ?? null) === $s['kto']) {
                self::$pdo->prepare('SET @hsh_sim_kto = ?, @hsh_sim_rola = ?')->execute([(int)$s['kto'], (int)$s['rola']]);
            }
        }
        return self::$pdo;
    }

    /** Chybu procedúry (SIGNAL 45000 s kódom) prevedie na DbChyba, inú chybu necháva. */
    private static function prelozChybu(\PDOException $e): \Throwable
    {
        $sprava = (string)($e->errorInfo[2] ?? '');
        if (($e->errorInfo[0] ?? '') === '45000' && \preg_match('/^[A-Z_0-9]{3,40}$/', $sprava) === 1) {
            return new DbChyba($sprava, 0, $e);
        }
        return $e;
    }

    /**
     * Zavolá uloženú procedúru a vráti riadky prvého výsledku.
     *
     * @param list<int|string|null> $parametre
     * @return list<array<string,mixed>>
     */
    public static function vola(string $procedura, array $parametre = []): array
    {
        if (!\in_array($procedura, self::POVOLENE, true) && !\in_array($procedura, self::moduly()['bez'], true)) {
            throw new \InvalidArgumentException('Nepovolena procedura');
        }
        $zastupne = \implode(',', \array_fill(0, \count($parametre), '?'));
        try {
            $stmt = self::pripojenie()->prepare("CALL {$procedura}({$zastupne})");
            $stmt->execute($parametre);
            $riadky = $stmt->columnCount() > 0 ? $stmt->fetchAll() : [];
            $stmt->closeCursor();
            return $riadky;
        } catch (\PDOException $e) {
            throw self::prelozChybu($e);
        }
    }

    /**
     * Zavolá procedúru s výstupnými parametrami na konci a vráti ich hodnoty v poradí.
     *
     * @param list<int|string|null> $parametre
     * @return list<int|string|null>
     */
    public static function volaOut(string $procedura, array $parametre = []): array
    {
        $pocetOut = self::POVOLENE_OUT[$procedura] ?? self::moduly()['out'][$procedura] ?? null;
        if ($pocetOut === null) {
            throw new \InvalidArgumentException('Nepovolena procedura');
        }
        $pdo = self::pripojenie();
        $zastupne = \array_fill(0, \count($parametre), '?');
        $premenne = [];
        for ($i = 1; $i <= $pocetOut; $i++) {
            $premenne[] = '@hsh_out' . $i;
        }
        try {
            $stmt = $pdo->prepare("CALL {$procedura}(" . \implode(',', \array_merge($zastupne, $premenne)) . ')');
            $stmt->execute($parametre);
            $stmt->closeCursor();
            $vysledok = $pdo->query('SELECT ' . \implode(',', $premenne))->fetch(PDO::FETCH_NUM);
            return \is_array($vysledok) ? \array_values($vysledok) : [];
        } catch (\PDOException $e) {
            throw self::prelozChybu($e);
        }
    }

    /**
     * Vykoná funkciu v jednej transakcii: pri úspechu commit, pri výnimke rollback.
     * Potrebné pre procedúry, ktoré vyžadujú transakciu (sp_pozvanky_prijmi, tokeny).
     *
     * @template T
     * @param callable():T $akcia
     * @return T
     */
    public static function transakcia(callable $akcia): mixed
    {
        $pdo = self::pripojenie();
        $pdo->beginTransaction();
        try {
            $vysledok = $akcia();
            $pdo->commit();
            return $vysledok;
        } catch (\Throwable $e) {
            if ($pdo->inTransaction()) {
                $pdo->rollBack();
            }
            throw $e;
        }
    }

    /** Chyby, ktoré procedúry hlásia ešte pred akoukoľvek zmenou, ale po zápise do auditu; audit sa nesmie stratiť. */
    private const AUDITOVANE = ['PRISTUP_ZAMIETNUTY', 'OVERENIE_2FA', 'DVOJFAKTOR_POVINNY'];

    /**
     * Zavolá meniacu procedúru v transakcii: zmena prebehne celá alebo vôbec a zámky držia do konca.
     *
     * @param list<int|string|null> $parametre
     * @param array{0:string,1:list<int|string|null>}|null $over kontrola v tej istej transakcii pred zmenou
     * @return list<mixed> riadky výsledku, pri procedúre s OUT parametrami ich hodnoty
     */
    public static function zmena(string $procedura, array $parametre = [], ?array $over = null): array
    {
        $chyba = null;
        $riadky = self::transakcia(static function () use ($procedura, $parametre, $over, &$chyba): array {
            try {
                if ($over !== null) {
                    self::vola($over[0], $over[1]);
                }
                return isset(self::POVOLENE_OUT[$procedura]) || isset(self::moduly()['out'][$procedura]) ? self::volaOut($procedura, $parametre) : self::vola($procedura, $parametre);
            } catch (DbChyba $e) {
                if (!\in_array($e->kod(), self::AUDITOVANE, true)) {
                    throw $e;
                }
                $chyba = $e;
                return [];
            }
        });
        if ($chyba !== null) {
            throw $chyba;
        }
        return $riadky;
    }
}
