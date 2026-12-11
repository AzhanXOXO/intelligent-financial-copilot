<?php
// GET  -> {client_id}: the Web client ID the app passes to Google.
// POST {id_token, currency_code?} -> same session as auth/login.php.
// A Google account signs in to the account with the same email, or a new
// account is created (without a password).
require_once __DIR__.'/../helpers/bootstrap.php';
require_once __DIR__.'/../helpers/google.php';

$method = method('GET', 'POST');
$clientId = google_client_id();
if ($clientId === '') respond(false, 'Google sign-in is not set up on the server yet.', null, 503);
if ($method === 'GET') respond(true, 'Google sign-in', ['client_id' => $clientId]);

$data = body();
$token = $data['id_token'] ?? null;
if (!is_string($token) || strlen($token) > 4096) respond(false, 'Google sign-in failed. Please try again.', null, 400);
$claims = verify_google_token($token, $clientId);
$sub = $claims['sub'];
$email = strtolower($claims['email']);

$row = query('SELECT * FROM users WHERE google_sub=?', [$sub])->fetch();
if ($row) respond(true, 'Logged in', session($row));

$row = query('SELECT * FROM users WHERE email=?', [$email])->fetch();
if ($row) {
    if ($row['google_sub'] !== null && $row['google_sub'] !== $sub) {
        respond(false, 'This email is linked to a different Google account.', null, 409);
    }
    // Google has verified the email, so link it to the existing account
    // (this also verifies an account that never entered its email code).
    query('UPDATE users SET google_sub=?, email_verified=1 WHERE id=?', [$sub, $row['id']]);
    query('DELETE FROM email_codes WHERE user_id=?', [$row['id']]);
    respond(true, 'Logged in', session($row));
}

$name = trim(preg_replace('/\s+/u', ' ', (string)($claims['name'] ?? '')));
if (mb_strlen($name) < 2) $name = explode('@', $email)[0];
$name = mb_substr(mb_strlen($name) < 2 ? 'Copilot user' : $name, 0, 100);
$currency = currency_code($data['currency_code'] ?? 'PKR');
$country = SUPPORTED_CURRENCIES[$currency];
try {
    query('INSERT INTO users(full_name,email,password_hash,google_sub,currency_code,country_code) VALUES(?,?,NULL,?,?,?)',
        [$name, $email, $sub, $currency, $country]);
} catch (PDOException $e) {
    // Two taps at once: the other request created the account first.
    if (($e->errorInfo[1] ?? 0) === 1062) {
        $row = query('SELECT * FROM users WHERE google_sub=?', [$sub])->fetch();
        if ($row) respond(true, 'Logged in', session($row));
    }
    throw $e;
}
$user = ['id' => (int)db()->lastInsertId(), 'full_name' => $name, 'email' => $email, 'currency_code' => $currency, 'country_code' => $country];
respond(true, 'Account created', session($user), 201);
