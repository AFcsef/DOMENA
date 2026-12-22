<?php
declare(strict_types=1);

namespace Hsh\Jadro;

/** Chyba hlásená uloženou procedúrou (jednotný kód, napr. PRISTUP_ZAMIETNUTY). */
final class DbChyba extends \RuntimeException
{
    public function kod(): string
    {
        return $this->getMessage();
    }
}
