<?php
declare(strict_types=1);

namespace Hsh\Jadro;

/** Správa relácie: prísne cookie, časové limity, nová relácia po prihlásení. */
final class Relacia
{
    private const NECINNOST = 1200;   // 20 minút
    private const CELKOVO   = 28800;  // 8 hodín
    private const CAKANIE_2FA = 300;  // 5 minút

    public static function zacni(): void
    {
        if (\session_status() === PHP_SESSION_ACTIVE) {
            return;
        }
        $https = Hlavicky::jeHttps();
        if (!$https && !Konfiguracia::lokalnyVyvoj()) {
            // bez HTTPS nezačíname reláciu (cookie by nešla bezpečne)
            return;
        }
        $priecinok = HSH_DATA . '/relacie';
        if (!\is_dir($priecinok)) {
            @\mkdir($priecinok, 0700, true);
        }
        \ini_set('session.use_strict_mode', '1');
        \ini_set('session.use_only_cookies', '1');
        \ini_set('session.use_trans_sid', '0');
        // trvalé prihlásenie nesmie zmazať upratovanie relácií po 24 minútach; limity nižšie stráži aplikácia
        \ini_set('session.gc_maxlifetime', '86400');
        \session_save_path($priecinok);
        \session_name($https ? '__Host-hsh' : 'hsh');
        \session_set_cookie_params([
            'lifetime' => 0,
            'path'     => '/',
            'domain'   => '',
            'secure'   => $https,
            'httponly' => true,
            'samesite' => 'Strict',
        ]);
        \session_start();

        $teraz = \time();
        if (!isset($_SESSION['zaciatok'])) {
            $_SESSION['zaciatok'] = $teraz;
            $_SESSION['posledna'] = $teraz;
        }
        // evidované prihlásenie sa dá odhlásiť z iného zariadenia; trvalé nemá limit nečinnosti
        $zaznam = $_SESSION['prihlasenie'] ?? null;
        $vyprsala = (\is_int($zaznam) && !\Hsh\Pouzivatelia\Prihlasenia::platne($zaznam, (int)(self::id() ?? 0)))
            || (empty($_SESSION['trvale'])
                && (($teraz - (int)$_SESSION['posledna']) > self::NECINNOST || ($teraz - (int)$_SESSION['zaciatok']) > self::CELKOVO));
        if ($vyprsala) {
            self::znic();
            self::zacni();
            return;
        }
        $_SESSION['posledna'] = $teraz;
        if (self::id() === null && !isset($_SESSION['cakanie2fa'])) {
            \Hsh\Pouzivatelia\Prihlasenia::obnov();
        }
    }

    /** ID prihláseného používateľa, alebo null. */
    public static function id(): ?int
    {
        $id = $_SESSION['id_pouzivatelia'] ?? null;
        return \is_int($id) && $id > 0 ? $id : null;
    }

    /** Dokončené prihlásenie: nová relácia a nový CSRF token. */
    public static function prihlas(int $id): void
    {
        \session_regenerate_id(true);
        // obnova relácie toho istého používateľa (napr. po zmene hesla) si nechá záznam o prihlásení
        $ponechat = self::id() === $id ? \array_intersect_key($_SESSION, ['prihlasenie' => 1, 'trvale' => 1, 'inde_videne' => 1]) : [];
        $_SESSION = $ponechat;
        $_SESSION['id_pouzivatelia'] = $id;
        $_SESSION['zaciatok'] = \time();
        $_SESSION['posledna'] = \time();
        Csrf::obnov();
    }

    public static function nastavCakanie2fa(int $id, string $meno, bool $zostat = false): void
    {
        \session_regenerate_id(true);
        $_SESSION = [];
        $_SESSION['zaciatok'] = \time();
        $_SESSION['posledna'] = \time();
        $_SESSION['cakanie2fa'] = ['id' => $id, 'meno' => $meno, 'do' => \time() + self::CAKANIE_2FA, 'zostat' => $zostat];
        Csrf::obnov();
    }

    /** @return array{id:int,meno:string,zostat:bool}|null */
    public static function cakanie2fa(): ?array
    {
        $c = $_SESSION['cakanie2fa'] ?? null;
        if (!\is_array($c) || !isset($c['id'], $c['meno'], $c['do']) || (int)$c['do'] < \time()) {
            unset($_SESSION['cakanie2fa']);
            return null;
        }
        return ['id' => (int)$c['id'], 'meno' => (string)$c['meno'], 'zostat' => !empty($c['zostat'])];
    }

    public static function zrusCakanie2fa(): void
    {
        unset($_SESSION['cakanie2fa']);
    }

    public static function znic(): void
    {
        if (\session_status() !== PHP_SESSION_ACTIVE) {
            return;
        }
        $_SESSION = [];
        $p = \session_get_cookie_params();
        \setcookie(\session_name(), '', [
            'expires'  => \time() - 3600,
            'path'     => $p['path'],
            'domain'   => $p['domain'],
            'secure'   => $p['secure'],
            'httponly' => true,
            'samesite' => 'Strict',
        ]);
        \session_destroy();
    }

    /**
     * Chránená stránka: bez prihlásenia presmeruje na prihlásenie, správcu bez 2FA na jeho nastavenie.
     * $ajBez2fa = true má len samotná stránka nastavenia 2FA.
     */
    public static function vyzadujPrihlasenie(bool $ajBez2fa = false): int
    {
        $id = self::id();
        if ($id === null) {
            \header('Location: /HRAME_STOLOVE_HRY/prihlasenie.php', true, 303);
            exit;
        }
        // účet musí byť aktívny a relácia nesmie byť staršia ako posledná zmena hesla
        try {
            $r = Db::vola('sp_pouzivatelia_relacia_platna', [$id, (int)($_SESSION['zaciatok'] ?? 0)]);
            $platna = (int)($r[0]['platna'] ?? 0) === 1;
        } catch (DbChyba) {
            $platna = false;
        }
        if (!$platna) {
            self::znic();
            \header('Location: /HRAME_STOLOVE_HRY/prihlasenie.php', true, 303);
            exit;
        }
        if (!$ajBez2fa && \Hsh\Pouzivatelia\StavOverenia::zablokovany($id)) {
            \header('Location: /HRAME_STOLOVE_HRY/nastavenie_2fa.php', true, 303);
            exit;
        }
        return $id;
    }
}
