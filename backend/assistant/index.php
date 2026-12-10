<?php
// POST {message, language, history:[{role:"user"|"assistant", text}]}
// Answers money questions with the user's own figures (via Gemini).
require_once __DIR__.'/../helpers/bootstrap.php';
require_once __DIR__.'/../helpers/assistant.php';

method('POST');
$user = user();
$input = body();
$message = text_field($input, 'message', 1, 500);
$language = $input['language'] ?? 'en';
if (!is_string($language) || !isset(ASSISTANT_LANGUAGES[$language])) $language = 'en';

$history = [];
$turns = $input['history'] ?? [];
if (!is_array($turns) || !array_is_list($turns)) respond(false, 'Invalid history', null, 400);
foreach (array_slice($turns, -8) as $turn) {
    if (!is_array($turn) || !in_array($turn['role'] ?? '', ['user', 'assistant'], true)
        || !is_string($turn['text'] ?? null) || trim($turn['text']) === '' || mb_strlen($turn['text']) > 2000) {
        respond(false, 'Invalid history', null, 400);
    }
    $history[] = ['role' => $turn['role'], 'text' => trim($turn['text'])];
}

$reply = gemini_reply(assistant_system_prompt($language, assistant_context($user)), $history, $message);
respond(true, 'Assistant reply', ['reply' => $reply]);
