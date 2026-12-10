<?php
// Local CLI only. Never serves credentials or performs setup over HTTP.
if (PHP_SAPI!=='cli') { http_response_code(404); exit; }
$pdo=new PDO('mysql:host=127.0.0.1;charset=utf8mb4',getenv('IFC_ADMIN_USER') ?: 'root',getenv('IFC_ADMIN_PASSWORD') ?: '',[PDO::ATTR_ERRMODE=>PDO::ERRMODE_EXCEPTION]);
$pdo->exec(file_get_contents(__DIR__.'/schema.sql'));
foreach (glob(__DIR__.'/migrations/*.sql') as $migration) $pdo->exec(file_get_contents($migration));
$config=__DIR__.'/config/local.php';
if (!is_file($config)) {
    $password=bin2hex(random_bytes(32));
    $pdo->exec("CREATE USER IF NOT EXISTS 'ifc_app'@'localhost' IDENTIFIED BY ".$pdo->quote($password));
    $pdo->exec("ALTER USER 'ifc_app'@'localhost' IDENTIFIED BY ".$pdo->quote($password));
    $pdo->exec("GRANT SELECT,INSERT,UPDATE,DELETE ON intelligent_financial_copilot.* TO 'ifc_app'@'localhost'");
    file_put_contents($config,"<?php\nreturn ".var_export(['user'=>'ifc_app','password'=>$password],true).";\n");
}
echo "Database and restricted API account ready.\n";
