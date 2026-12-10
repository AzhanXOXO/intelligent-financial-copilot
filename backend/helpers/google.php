<?php
declare(strict_types=1);

/** Web client ID: environment variable first, then config/google.php. */
function google_client_id(): string {
    $env = getenv('IFC_GOOGLE_CLIENT_ID');
    if ($env) return trim($env);
    $file = __DIR__.'/../config/google.php';
    $local = is_file($file) ? require $file : [];
    return trim((string)($local['web_client_id'] ?? ''));
}

function base64url_decode(string $value): string|false {
    $value = strtr($value, '-_', '+/');
    return base64_decode($value.str_repeat('=', (4 - strlen($value) % 4) % 4), true);
}

/** Google's current signing certificates (PEM, by key id), cached until they expire. */
function google_certificates(bool $refresh = false): array {
    $cache = sys_get_temp_dir().'/ifc_google_certs.json';
    if (!$refresh && is_file($cache)) {
        $saved = json_decode((string)file_get_contents($cache), true);
        if (is_array($saved) && ($saved['expires'] ?? 0) > time() && is_array($saved['certs'] ?? null)) return $saved['certs'];
    }
    $curl = curl_init('https://www.googleapis.com/oauth2/v1/certs');
    curl_setopt_array($curl, [CURLOPT_RETURNTRANSFER => true, CURLOPT_HEADER => true, CURLOPT_CONNECTTIMEOUT => 8, CURLOPT_TIMEOUT => 15]);
    $raw = curl_exec($curl);
    $status = (int)curl_getinfo($curl, CURLINFO_HTTP_CODE);
    $headerSize = (int)curl_getinfo($curl, CURLINFO_HEADER_SIZE);
    $error = curl_error($curl);
    curl_close($curl);
    if ($raw === false || $status !== 200) {
        error_log('IFC Google certs: '.($error ?: 'HTTP '.$status));
        respond(false, 'The server could not reach Google. Check the laptop’s internet connection.', null, 502);
    }
    $certs = json_decode(substr($raw, $headerSize), true);
    if (!is_array($certs) || !$certs) respond(false, 'The server could not reach Google. Check the laptop’s internet connection.', null, 502);
    $maxAge = preg_match('/max-age=(\d+)/i', substr($raw, 0, $headerSize), $m) ? (int)$m[1] : 3600;
    @file_put_contents($cache, json_encode(['expires' => time() + min($maxAge, 86400), 'certs' => $certs]), LOCK_EX);
    return $certs;
}

/**
 * Checks a Google ID token (signature, issuer, audience, expiry) and returns
 * its claims. Stops with 401 when the token cannot be trusted.
 */
function verify_google_token(string $token, string $clientId): array {
    $invalid = fn() => respond(false, 'Google sign-in failed. Please try again.', null, 401);
    $parts = explode('.', $token);
    if (count($parts) !== 3) $invalid();
    $header = json_decode((string)base64url_decode($parts[0]), true);
    $claims = json_decode((string)base64url_decode($parts[1]), true);
    $signature = base64url_decode($parts[2]);
    if (!is_array($header) || !is_array($claims) || $signature === false) $invalid();
    if (($header['alg'] ?? '') !== 'RS256' || !is_string($header['kid'] ?? null)) $invalid();

    $certs = google_certificates();
    // Google rotates keys; fetch again once if the key id is new.
    if (!isset($certs[$header['kid']])) $certs = google_certificates(true);
    $pem = $certs[$header['kid']] ?? null;
    if (!is_string($pem)) $invalid();
    $key = openssl_pkey_get_public($pem);
    if ($key === false || openssl_verify($parts[0].'.'.$parts[1], $signature, $key, OPENSSL_ALGO_SHA256) !== 1) $invalid();

    $now = time();
    $audience = $claims['aud'] ?? '';
    if (!in_array($claims['iss'] ?? '', ['accounts.google.com', 'https://accounts.google.com'], true)
        || !(is_string($audience) ? hash_equals($clientId, $audience) : in_array($clientId, (array)$audience, true))
        || !is_int($claims['exp'] ?? null) || $claims['exp'] < $now - 60
        || (is_int($claims['iat'] ?? null) && $claims['iat'] > $now + 300)
        || !is_string($claims['sub'] ?? null) || $claims['sub'] === '' || strlen($claims['sub']) > 255) {
        $invalid();
    }
    if (($claims['email_verified'] ?? false) !== true && ($claims['email_verified'] ?? '') !== 'true') {
        respond(false, 'Your Google account email is not verified.', null, 403);
    }
    if (!is_string($claims['email'] ?? null) || !filter_var($claims['email'], FILTER_VALIDATE_EMAIL)) $invalid();
    return $claims;
}
