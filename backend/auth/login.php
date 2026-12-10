<?php
require_once __DIR__.'/../helpers/bootstrap.php';
method('POST'); $data=body(); $email=strtolower(text_field($data,'email',3,254));
$password=$data['password'] ?? null;
if (!is_string($password) || strlen($password)>72) respond(false,'Invalid email or password',null,401);
$row=query('SELECT * FROM users WHERE email=?',[$email])->fetch();
// Accounts created with Google have no password.
if ($row && $row['password_hash']===null) respond(false,'This account uses Google sign-in. Tap Continue with Google.',null,401);
if (!$row ||!password_verify($password,$row['password_hash'])) respond(false,'Invalid email or password',null,401);
if (password_needs_rehash($row['password_hash'],PASSWORD_DEFAULT)) query('UPDATE users SET password_hash=? WHERE id=?',[password_hash($password,PASSWORD_DEFAULT),$row['id']]);
respond(true,'Logged in',session($row));
