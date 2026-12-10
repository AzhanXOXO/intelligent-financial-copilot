<?php
// POST {text, today:"YYYY-MM-DD"}
// Turns a spoken sentence into a transaction draft. Nothing is saved here:
// the app fills its form with the draft and the user taps Save.
require_once __DIR__.'/../helpers/bootstrap.php';
require_once __DIR__.'/../helpers/assistant.php';

method('POST');
user();
$input = body();
$text = text_field($input, 'text', 2, 300);

// The phone's date, so "today" and "yesterday" match the user's time zone.
$utc = new DateTimeImmutable('now', new DateTimeZone('UTC'));
$today = $input['today'] ?? null;
$parsed = is_string($today) ? DateTimeImmutable::createFromFormat('!Y-m-d', $today) : false;
if (!$parsed || $parsed->format('Y-m-d') !== $today
    || abs($parsed->getTimestamp() - $utc->setTime(0, 0)->getTimestamp()) > 86400) {
    $today = $utc->format('Y-m-d');
}

respond(true, 'Transaction draft', parse_transaction($text, $today));
