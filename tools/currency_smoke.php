<?php
declare(strict_types=1);
if (PHP_SAPI !== 'cli') exit(1);
$base='http://172.20.10.3/intelligent_financial_copilot_api/';
$checks=0;
function check(bool $ok,string $message): void { global $checks; if (!$ok) throw new RuntimeException($message); ++$checks; echo "PASS $message\n"; }
function api(string $path,string $method='GET',?array $body=null,?string $token=null,int $expected=200): mixed {
    global $base;
    $context=stream_context_create(['http'=>['method'=>$method,'header'=>"Content-Type: application/json\r\n".($token ? "Authorization: Bearer $token\r\n" : ''),'content'=>$body===null?'':json_encode($body),'ignore_errors'=>true,'timeout'=>15]]);
    $raw=file_get_contents($base.$path,false,$context);
    preg_match('/\s(\d{3})\s/',$http_response_header[0],$match);
    $status=(int)$match[1];
    if ($status!==$expected) throw new RuntimeException("$path returned $status: $raw");
    $result=json_decode($raw,true,32,JSON_THROW_ON_ERROR);
    check($result['success']===($expected<400),"$method $path [$status]");
    return $result['data'];
}
$credentials=json_decode(file_get_contents(__DIR__.'/../build/verification/e2e-credentials.json'),true,32,JSON_THROW_ON_ERROR);
$login=['email'=>$credentials['TEST_EMAIL'],'password'=>$credentials['TEST_PASSWORD']];
$pdo=new PDO('mysql:host=127.0.0.1;dbname=intelligent_financial_copilot;charset=utf8mb4','root','',[PDO::ATTR_ERRMODE=>PDO::ERRMODE_EXCEPTION]);
$auth=api('auth/login.php','POST',$login); $uid=$auth['user']['id']; $token=$auth['token'];
check($auth['user']['currency_code']==='PKR' && $auth['user']['country_code']==='PK','existing account defaults to Pakistan / PKR');
$otherBefore=$pdo->query('SELECT id,currency_code,country_code FROM users WHERE id<>'.(int)$uid.' ORDER BY id')->fetchAll(PDO::FETCH_ASSOC);
$dashboard=api('dashboard/index.php','GET',null,$token);
$transactions=api('transactions/index.php','GET',null,$token);
$budgets=api('budgets/index.php','GET',null,$token);
api('profile/update_currency.php','PUT',['currency_code'=>'USD'],null,401);
foreach (['XYZ','',123,['USD'],null] as $invalid) api('profile/update_currency.php','PUT',['currency_code'=>$invalid],$token,400);
$currencies=['USD'=>'US','GBP'=>'GB','EUR'=>'EU','AED'=>'AE','SAR'=>'SA','QAR'=>'QA','KWD'=>'KW','CAD'=>'CA','AUD'=>'AU','INR'=>'IN','CNY'=>'CN','JPY'=>'JP','TRY'=>'TR','PKR'=>'PK'];
foreach ($currencies as $code=>$country) {
    $user=api('profile/update_currency.php','PUT',['currency_code'=>strtolower($code),'country_code'=>'XX','user_id'=>999999],$token);
    check($user['currency_code']===$code && $user['country_code']===$country,'validated currency and derived country '.$code);
    $me=api('auth/me.php','GET',null,$token);
    check($me['currency_code']===$code,'fresh session validation persists '.$code);
    api('auth/logout.php','POST',[],$token);
    api('auth/me.php','GET',null,$token,401);
    $auth=api('auth/login.php','POST',$login); $token=$auth['token'];
    check($auth['user']['currency_code']===$code,'logout/login persists '.$code);
    check(api('dashboard/index.php','GET',null,$token)===$dashboard,'SQL aggregates unchanged '.$code);
    check(api('transactions/index.php','GET',null,$token)===$transactions,'transaction numbers unchanged '.$code);
    check(api('budgets/index.php','GET',null,$token)===$budgets,'budget numbers unchanged '.$code);
}
$otherAfter=$pdo->query('SELECT id,currency_code,country_code FROM users WHERE id<>'.(int)$uid.' ORDER BY id')->fetchAll(PDO::FETCH_ASSOC);
check($otherBefore===$otherAfter,'other users unaffected by client user_id');
api('auth/logout.php','POST',[],$token);
$password=bin2hex(random_bytes(16));
foreach ([null,'AED'] as $currency) {
    $body=['full_name'=>'Currency Validation','email'=>'currency.'.bin2hex(random_bytes(6)).'@example.test','password'=>$password];
    if ($currency!==null) $body['currency_code']=$currency;
    $registered=api('auth/register.php','POST',$body,null,201);
    check($registered['user']['currency_code']===($currency ?? 'PKR'),'registration default / optional currency');
    api('auth/logout.php','POST',[],$registered['token']);
}
api('auth/register.php','POST',['full_name'=>'Invalid Currency','email'=>'invalid.currency@example.test','password'=>$password,'currency_code'=>'ZZZ'],null,400);
require __DIR__.'/currency_snapshot.php';
echo "$checks currency checks passed.\n";
