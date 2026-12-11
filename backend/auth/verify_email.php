<?php
// POST {email, code} -> signs in once the 6-digit code from the email matches.
require_once __DIR__.'/../helpers/bootstrap.php';
require_once __DIR__.'/../helpers/verification.php';

method('POST');
$data = body();
$email = strtolower(text_field($data, 'email', 3, 254));
$code = $data['code'] ?? '';
if (!is_string($code) || !preg_match('/^\d{6}$/D', $code)) respond(false, 'Enter the 6-digit code.', null, 400);

$user = query('SELECT * FROM users WHERE email=?', [$email])->fetch();
if (!$user) respond(false, 'That code is not correct.', null, 400);
if ((int)$user['email_verified'] === 1) respond(false, 'This email is already verified. Please log in.', null, 409);

$row = query('SELECT code_hash, attempts, expires_at<UTC_TIMESTAMP() AS expired FROM email_codes WHERE user_id=?', [$user['id']])->fetch();
if (!$row || (int)$row['expired'] === 1) respond(false, 'This code has expired. Tap Resend code.', null, 410);
if ((int)$row['attempts'] >= CODE_ATTEMPTS) respond(false, 'Too many wrong codes. Tap Resend code for a new one.', null, 429);
if (!password_verify($code, $row['code_hash'])) {
    query('UPDATE email_codes SET attempts=attempts+1 WHERE user_id=?', [$user['id']]);
    $left = CODE_ATTEMPTS - (int)$row['attempts'] - 1;
    respond(false, $left > 0 ? 'That code is not correct.' : 'Too many wrong codes. Tap Resend code for a new one.', ['attempts_left' => $left], 400);
}

query('UPDATE users SET email_verified=1 WHERE id=?', [$user['id']]);
query('DELETE FROM email_codes WHERE user_id=?', [$user['id']]);
respond(true, 'Email verified', session($user));
