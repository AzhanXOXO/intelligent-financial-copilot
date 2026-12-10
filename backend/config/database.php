<?php
declare(strict_types=1);
function db(): PDO {
    static $pdo;
    if (!$pdo) {
        $local = is_file(__DIR__.'/local.php') ? require __DIR__.'/local.php' : [];
        $pdo = new PDO('mysql:host='.(getenv('IFC_DB_HOST') ?: '127.0.0.1').';dbname=intelligent_financial_copilot;charset=utf8mb4',
            getenv('IFC_DB_USER') ?: ($local['user'] ?? 'ifc_app'),
            getenv('IFC_DB_PASSWORD') ?: ($local['password'] ?? ''),
            [PDO::ATTR_ERRMODE=>PDO::ERRMODE_EXCEPTION, PDO::ATTR_DEFAULT_FETCH_MODE=>PDO::FETCH_ASSOC, PDO::ATTR_EMULATE_PREPARES=>false]);
        $pdo->exec("SET time_zone = '+00:00'");
    }
    return $pdo;
}
