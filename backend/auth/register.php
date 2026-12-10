<?php
require_once __DIR__.'/../helpers/bootstrap.php';
method('POST'); $data=body();
$name=text_field($data,'full_name',2,100);
$email=strtolower(text_field($data,'email',3,254));
if (!filter_var($email,FILTER_VALIDATE_EMAIL)) respond(false,'Invalid email',null,400);
$password=$data['password'] ?? '';
if (!is_string($password) || strlen($password)<8 || strlen($password)>72) respond(false,'Password must contain 8 to 72 bytes',null,400);
$currency=currency_code($data['currency_code'] ?? 'PKR');
$country=SUPPORTED_CURRENCIES[$currency];
try {
    query('INSERT INTO users(full_name,email,password_hash,currency_code,country_code) VALUES(?,?,?,?,?)',[$name,$email,password_hash($password,PASSWORD_DEFAULT),$currency,$country]);
} catch (PDOException $e) { if (($e->errorInfo[1] ?? 0)===1062) respond(false,'Email already registered',null,409); throw $e; }
$user=['id'=>(int)db()->lastInsertId(),'full_name'=>$name,'email'=>$email,'currency_code'=>$currency,'country_code'=>$country];
respond(true,'Account created',session($user),201);
