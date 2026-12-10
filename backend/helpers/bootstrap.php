<?php
declare(strict_types=1);
ini_set('display_errors', '0');
header('Content-Type: application/json; charset=utf-8');
header('Cache-Control: no-store');
header('X-Content-Type-Options: nosniff');
// Native Android does not require CORS. Browser access is explicitly opt-in.
$origin = getenv('IFC_CORS_ORIGIN');
if ($origin && ($_SERVER['HTTP_ORIGIN'] ?? '') === $origin) {
    header('Access-Control-Allow-Origin: '.$origin);
    header('Vary: Origin');
    header('Access-Control-Allow-Headers: Content-Type, Authorization');
    header('Access-Control-Allow-Methods: GET, POST, PUT, DELETE, OPTIONS');
}
set_exception_handler(function (Throwable $e): void {
    error_log('IFC API: '.$e->getMessage());
    respond(false, 'The server could not complete the request.', null, 500);
});
require_once __DIR__.'/../config/database.php';
require_once __DIR__.'/currencies.php';
function respond(bool $success, string $message, mixed $data=null, int $status=200): never {
    http_response_code($status);
    echo json_encode(['success'=>$success,'message'=>$message,'data'=>$data], JSON_UNESCAPED_UNICODE | JSON_THROW_ON_ERROR);
    exit;
}
if (($_SERVER['REQUEST_METHOD'] ?? '') === 'OPTIONS') respond(true, 'OK');
function method(string ...$allowed): string {
    $method = $_SERVER['REQUEST_METHOD'] ?? 'GET';
    if (!in_array($method,$allowed,true)) { header('Allow: '.implode(', ',$allowed)); respond(false,'Method not allowed',null,405); }
    return $method;
}
function body(): array {
    if ((int)($_SERVER['CONTENT_LENGTH'] ?? 0) > 16384) respond(false,'Request is too large',null,413);
    try { $value=json_decode(file_get_contents('php://input'),true,32,JSON_THROW_ON_ERROR); }
    catch (JsonException) { respond(false,'Invalid JSON',null,400); }
    if (!is_array($value) || array_is_list($value) && $value !== []) respond(false,'Expected a JSON object',null,400);
    return $value;
}
function query(string $sql, array $params=[]): PDOStatement {
    $stmt=db()->prepare($sql); $stmt->execute($params); return $stmt;
}
function text_field(array $input,string $key,int $min,int $max): string {
    $value=$input[$key] ?? null;
    if (!is_string($value)) respond(false,'Invalid '.$key,null,400);
    $value=trim($value);
    if (mb_strlen($value)<$min || mb_strlen($value)>$max) respond(false,'Invalid '.$key,null,400);
    return $value;
}
function positive_id(mixed $value): int {
    if (filter_var($value,FILTER_VALIDATE_INT) === false || (int)$value<=0) respond(false,'Invalid id',null,400);
    return (int)$value;
}
function amount(array $input): string {
    $value=$input['amount'] ?? '';
    if (!is_string($value) && !is_int($value)) respond(false,'Amount must be a decimal string',null,400);
    $value=(string)$value;
    if (!preg_match('/^\d{1,11}(\.\d{1,2})?$/D',$value) || cents($value)<=0) respond(false,'Invalid amount',null,400);
    return $value;
}
function cents(string|int $value): int {
    $value=(string)$value; $negative=str_starts_with($value,'-');
    $parts=explode('.',ltrim($value,'-'));
    $cents=(int)$parts[0]*100+(int)str_pad(substr($parts[1] ?? '',0,2),2,'0');
    return $negative ? -$cents : $cents;
}
function period(array $input): array {
    $month=filter_var($input['month'] ?? gmdate('n'),FILTER_VALIDATE_INT);
    $year=filter_var($input['year'] ?? gmdate('Y'),FILTER_VALIDATE_INT);
    if (!$month || $month<1 || $month>12 || !$year || $year<2000 || $year>2100) respond(false,'Invalid month or year',null,400);
    $start=sprintf('%04d-%02d-01',$year,$month);
    return [$month,$year,$start,(new DateTimeImmutable($start))->modify('+1 month')->format('Y-m-d')];
}
function user(): array {
    $headers=function_exists('getallheaders') ? array_change_key_case(getallheaders(), CASE_LOWER) : [];
    $header=$_SERVER['HTTP_AUTHORIZATION'] ?? $_SERVER['REDIRECT_HTTP_AUTHORIZATION'] ?? $headers['authorization'] ?? '';
    if (!preg_match('/^Bearer ([a-f0-9]{64})$/D',$header,$match)) respond(false,'Please log in',null,401);
    $user=query('SELECT u.id,u.full_name,u.email,u.currency_code,u.country_code,s.id AS session_id FROM user_sessions s JOIN users u ON u.id=s.user_id WHERE s.token_hash=? AND s.expires_at>UTC_TIMESTAMP()', [hash('sha256',$match[1])])->fetch();
    if (!$user) respond(false,'Your session expired. Please log in again.',null,401);
    return $user;
}
function public_user(array $user): array {
    $code=$user['currency_code'] ?? 'PKR';
    if (!isset(SUPPORTED_CURRENCIES[$code])) $code='PKR';
    return ['id'=>(int)$user['id'],'full_name'=>$user['full_name'],'email'=>$user['email'],
        'currency_code'=>$code,'country_code'=>$user['country_code'] ?? SUPPORTED_CURRENCIES[$code]];
}
function session(array $user): array {
    $token=bin2hex(random_bytes(32));
    query('INSERT INTO user_sessions(user_id,token_hash,expires_at) VALUES(?,?,DATE_ADD(UTC_TIMESTAMP(),INTERVAL 30 DAY))',[$user['id'],hash('sha256',$token)]);
    return ['user'=>public_user($user),'token'=>$token,'expires_in'=>2592000];
}
function category(int $id, ?string $type=null): array {
    $row=query('SELECT * FROM categories WHERE id=?',[$id])->fetch();
    if (!$row || ($type!==null && $row['type']!==$type)) respond(false,'Category must match transaction type',null,400);
    return $row;
}
function transaction_row(array $row): array {
    $row['id']=(string)$row['id']; $row['category_id']=(int)$row['category_id'];
    $row['amount_cents']=cents($row['amount']); return $row;
}
function transaction_fields(array $data): array {
    $type=$data['type'] ?? '';
    if (!in_array($type,['income','expense'],true)) respond(false,'Invalid transaction type',null,400);
    $id=positive_id($data['category_id'] ?? null); category($id,$type);
    $date=text_field($data,'transaction_date',10,10);
    $parsed=DateTimeImmutable::createFromFormat('!Y-m-d',$date);
    if (!$parsed || $parsed->format('Y-m-d')!==$date || $date<'2000-01-01' || $date>'2100-12-31') respond(false,'Invalid date',null,400);
    return [$id,$type,amount($data),text_field($data,'description',1,255),$date];
}
const TRANSACTION_SELECT='SELECT t.id,t.category_id,t.type,t.amount,t.description,t.transaction_date,c.name AS category FROM transactions t JOIN categories c ON c.id=t.category_id';
