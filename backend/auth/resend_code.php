<?php
// POST {email} -> emails a new code to an account that is not verified yet.
// The answer is the same whether or not the account exists.
require_once __DIR__.'/../helpers/bootstrap.php';
require_once __DIR__.'/../helpers/verification.php';

method('POST');
$data = body();
$email = strtolower(text_field($data, 'email', 3, 254));
$user = query('SELECT * FROM users WHERE email=? AND email_verified=0', [$email])->fetch();
if ($user && verification_enabled()) {
    $problem = send_verification_code($user);
    if ($problem !== null) respond(false, $problem, null, str_contains($problem, 'could not be sent') ? 502 : 429);
}
respond(true, 'If this account needs verification, a new code was sent.');
