<?php
declare(strict_types=1);

// PRÍKLAD štruktúry konfigurácie. Skutočný súbor `konfiguracia.php` je len na serveri (/conf/HRAME_STOLOVE_HRY/),
// má práva 600 a nikdy sa nedáva do repozitára. Tu sú len zástupné hodnoty.
return [
    'db' => [
        'host' => 'DOPLNIT',
        'port' => 3306,
        'nazov' => 'DOPLNIT',
        'pouzivatel' => 'DOPLNIT',
        'heslo' => 'DOPLNIT',
    ],
    'kluce' => [
        'hmac' => 'DOPLNIT_BASE64_32_BAJTOV_ALEBO_VIAC',
        'sifrovanie' => 'DOPLNIT_BASE64_PRESNE_32_BAJTOV',
    ],
    'povolene_hosty' => ['www.rodina-ml.com', 'rodina-ml.com'],
    'zakladna_url' => 'https://DOPLNIT.example',
    'hsts_sekundy' => 300,
    'vyvoj_bez_https' => false,
];
