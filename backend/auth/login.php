<?php
require_once __DIR__.'/../helpers/bootstrap.php';
require_once __DIR__.'/../helpers/verification.php';
method('POST'); $data=body(); $email=strtolower(text_field($data,'email',3,254));
$password=$data['password'] ?? null;
if (!is_string($password) || strlen($password)>72) respond(false,'Invalid email or password',null,401);
$row=query('SELECT * FROM users WHERE email=?',[$email])->fetch();
// Accounts created with Google have no password.
if ($row && $row['password_hash']===null) respond(false,'This account uses Google sign-in. Tap Continue with Google.',null,401);
if (!$row ||!password_verify($password,$row['password_hash'])) respond(false,'Invalid email or password',null,401);
if (password_needs_rehash($row['password_hash'],PASSWORD_DEFAULT)) query('UPDATE users SET password_hash=? WHERE id=?',[password_hash($password,PASSWORD_DEFAULT),$row['id']]);
if ((int)$row['email_verified']!==1) {
    if (!verification_enabled()) {
        query('UPDATE users SET email_verified=1 WHERE id=?',[$row['id']]);
    } else {
        // The right password, but the email is not verified yet: send a fresh code
        // (unless one was sent in the last minute, which is still valid).
        send_verification_code($row);
        verification_required($row,'Verify your email first. Enter the code we sent you.',403);
    }
}
respond(true,'Logged in',session($row));
