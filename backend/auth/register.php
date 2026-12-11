<?php
require_once __DIR__.'/../helpers/bootstrap.php';
require_once __DIR__.'/../helpers/verification.php';
method('POST'); $data=body();
$name=text_field($data,'full_name',2,100);
$email=strtolower(text_field($data,'email',3,254));
if (!filter_var($email,FILTER_VALIDATE_EMAIL)) respond(false,'Invalid email',null,400);
$password=$data['password'] ?? '';
if (!is_string($password) || strlen($password)<8 || strlen($password)>72) respond(false,'Password must contain 8 to 72 bytes',null,400);
$currency=currency_code($data['currency_code'] ?? 'PKR');
$country=SUPPORTED_CURRENCIES[$currency];
$verify=verification_enabled();
$hash=password_hash($password,PASSWORD_DEFAULT);

$existing=query('SELECT * FROM users WHERE email=?',[$email])->fetch();
if ($existing) {
    // An account that never entered its code can sign up again (new details, new code).
    if (!$verify || (int)$existing['email_verified']===1) respond(false,'Email already registered',null,409);
    query('UPDATE users SET full_name=?,password_hash=?,currency_code=?,country_code=? WHERE id=?',[$name,$hash,$currency,$country,$existing['id']]);
    $id=(int)$existing['id'];
} else {
    try {
        query('INSERT INTO users(full_name,email,password_hash,email_verified,currency_code,country_code) VALUES(?,?,?,?,?,?)',[$name,$email,$hash,$verify?0:1,$currency,$country]);
    } catch (PDOException $e) { if (($e->errorInfo[1] ?? 0)===1062) respond(false,'Email already registered',null,409); throw $e; }
    $id=(int)db()->lastInsertId();
}
$user=['id'=>$id,'full_name'=>$name,'email'=>$email,'currency_code'=>$currency,'country_code'=>$country];

// Without config/mail.php the account is ready at once, as before.
if (!$verify) respond(true,'Account created',session($user),201);

$problem=send_verification_code($user);
if ($problem!==null && str_contains($problem,'could not be sent')) respond(false,$problem,null,502);
respond(true,'We sent a 6-digit code to your email.',['verification_required'=>true,'email'=>$email],202);
