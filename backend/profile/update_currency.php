<?php
require_once __DIR__.'/../helpers/bootstrap.php';
method('PUT','POST'); $user=user(); $data=body();
$code=currency_code($data['currency_code'] ?? null);
$country=SUPPORTED_CURRENCIES[$code];
// Update only the authenticated profile. Never touch transaction or budget values.
query('UPDATE users SET currency_code=?,country_code=? WHERE id=?',[$code,$country,$user['id']]);
$user['currency_code']=$code; $user['country_code']=$country;
respond(true,'Account currency updated. Existing values were not converted.',public_user($user));
