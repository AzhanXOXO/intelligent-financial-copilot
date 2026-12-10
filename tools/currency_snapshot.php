<?php
// CLI-only verification: compare every ledger row, including exact decimals and timestamps.
if (PHP_SAPI !== 'cli') exit(1);
$pdo = new PDO('mysql:host=127.0.0.1;dbname=intelligent_financial_copilot;charset=utf8mb4', 'root', '', [PDO::ATTR_ERRMODE=>PDO::ERRMODE_EXCEPTION]);
$snapshot=[];
foreach (['transactions','budgets'] as $table) {
    $rows=$pdo->query('SELECT * FROM '.$table.' ORDER BY id')->fetchAll(PDO::FETCH_ASSOC);
    $snapshot[$table]=['count'=>count($rows),'sha256'=>hash('sha256',json_encode($rows,JSON_THROW_ON_ERROR))];
}
$file=__DIR__.'/../build/verification/currency-ledger-before.json';
if (($argv[1] ?? '')==='record') {
    if (is_file($file)) throw new RuntimeException('Snapshot already exists; refusing to overwrite baseline.');
    file_put_contents($file,json_encode($snapshot,JSON_PRETTY_PRINT));
    echo "Recorded original ledger fingerprints.\n";
} else {
    if ($snapshot!==json_decode(file_get_contents($file),true)) throw new RuntimeException('Ledger changed!');
    echo "PASS: Every transaction and budget row is byte-for-byte unchanged.\n";
}
echo json_encode($snapshot,JSON_PRETTY_PRINT)."\n";
