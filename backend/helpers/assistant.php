<?php
declare(strict_types=1);
require_once __DIR__.'/analytics.php';

/** Gemini settings: environment variables win, then config/ai.php. */
function assistant_config(): array {
    $file = __DIR__.'/../config/ai.php';
    $local = is_file($file) ? require $file : [];
    return [
        'key' => getenv('IFC_GEMINI_API_KEY') ?: ($local['gemini_api_key'] ?? ''),
        'model' => getenv('IFC_GEMINI_MODEL') ?: ($local['gemini_model'] ?? 'gemini-3.5-flash-lite'),
    ];
}

function money_text(int $cents, string $currency): string {
    return $currency.' '.number_format($cents / 100, 2);
}

/**
 * This month's figures for the signed-in user, as plain text for the model.
 * No name, email or transaction descriptions are included: only totals.
 */
function assistant_context(array $user): string {
    $id = (int)$user['id'];
    $currency = $user['currency_code'] ?: 'PKR';
    $now = new DateTimeImmutable('now', new DateTimeZone('UTC'));
    $period = period(['month' => (int)$now->format('n'), 'year' => (int)$now->format('Y')]);
    [, , $start, $end] = $period;
    $daysInMonth = (int)$now->format('t');
    $daysLeft = $daysInMonth - (int)$now->format('j') + 1;

    $month = query("SELECT COALESCE(SUM(CASE WHEN type='income' THEN amount ELSE 0 END),0) AS income,COALESCE(SUM(CASE WHEN type='expense' THEN amount ELSE 0 END),0) AS expenses FROM transactions WHERE user_id=? AND transaction_date>=? AND transaction_date<?", [$id, $start, $end])->fetch();
    $balance = query("SELECT COALESCE(SUM(CASE WHEN type='income' THEN amount ELSE -amount END),0) FROM transactions WHERE user_id=?", [$id])->fetchColumn();
    $income = cents($month['income']);
    $expenses = cents($month['expenses']);

    $categories = query("SELECT c.name,SUM(t.amount) AS amount FROM transactions t JOIN categories c ON c.id=t.category_id WHERE t.user_id=? AND t.type='expense' AND t.transaction_date>=? AND t.transaction_date<? GROUP BY c.name ORDER BY SUM(t.amount) DESC", [$id, $start, $end])->fetchAll();

    // Average spending over the three full months before this one.
    $threeAgo = $now->modify('first day of this month')->modify('-3 months')->format('Y-m-d');
    $past = query("SELECT COALESCE(SUM(CASE WHEN type='income' THEN amount ELSE 0 END),0) AS income,COALESCE(SUM(CASE WHEN type='expense' THEN amount ELSE 0 END),0) AS expenses FROM transactions WHERE user_id=? AND transaction_date>=? AND transaction_date<?", [$id, $threeAgo, $start])->fetch();

    $budget = budget_data($id, $period);
    $plan = $budget['amount_cents'] > 0 ? $budget['amount_cents'] : $income;
    $left = $plan - $expenses;

    $lines = [];
    $lines[] = "Currency: $currency";
    $lines[] = 'Today: '.$now->format('Y-m-d').", $daysLeft day(s) left in this month including today";
    $lines[] = 'Current balance (all time): '.money_text(cents((string)$balance), $currency);
    $lines[] = 'This month income: '.money_text($income, $currency);
    $lines[] = 'This month expenses: '.money_text($expenses, $currency);
    $lines[] = $budget['amount_cents'] > 0
        ? 'Monthly budget: '.money_text($budget['amount_cents'], $currency).', left: '.money_text($budget['remaining_cents'], $currency)
        : 'Monthly budget: not set';
    if ($plan > 0) {
        $basis = $budget['amount_cents'] > 0 ? 'budget' : 'income';
        $daily = $left > 0 ? intdiv($left, max(1, $daysLeft)) : 0;
        $lines[] = "Safe to spend per day for the rest of the month (based on $basis): ".money_text($daily, $currency)
            .($left < 0 ? ' (already over by '.money_text(-$left, $currency).')' : '');
    }
    $lines[] = 'Average per month over the previous 3 months: income '.money_text(intdiv(cents($past['income']), 3), $currency)
        .', expenses '.money_text(intdiv(cents($past['expenses']), 3), $currency);
    $lines[] = 'This month spending by category:';
    if (!$categories) $lines[] = '- (no expenses yet)';
    foreach ($categories as $row) {
        $spent = cents($row['amount']);
        $share = $expenses > 0 ? round($spent * 100 / $expenses) : 0;
        $lines[] = '- '.$row['name'].': '.money_text($spent, $currency)." ($share% of spending)";
    }
    foreach ($budget['budgets'] as $row) {
        if ($row['category'] === null) continue;
        $lines[] = 'Budget for '.$row['category'].': '.money_text($row['amount_cents'], $currency)
            .', spent '.money_text($row['spent_cents'], $currency)
            .($row['remaining_cents'] < 0 ? ' (OVER budget)' : '');
    }
    return implode("\n", $lines);
}

const ASSISTANT_LANGUAGES = ['en' => 'English', 'ar' => 'Arabic', 'ur' => 'Urdu (Urdu script)', 'es' => 'Spanish'];

function assistant_system_prompt(string $language, string $context): string {
    $name = ASSISTANT_LANGUAGES[$language];
    return <<<PROMPT
You are Copilot, the money helper inside a personal finance app used mostly by university students.
Help the user save money, plan daily spending and understand where their money goes, using the figures below.

Rules:
- Always reply in $name, even if the user writes in another language or mixes languages (for example Roman Urdu).
- Use only the figures given below. Never invent transactions, income or balances. If something is missing, say so and suggest adding it in the app.
- Show the arithmetic briefly when you give a number (for example "20,000 ÷ 4 months = 5,000 per month").
- Be practical and specific to the user's categories. Keep replies short: at most about 120 words, short paragraphs or a few bullet points, plain text without Markdown headings or tables.
- Give general budgeting and saving guidance only. Do not recommend specific stocks, cryptocurrencies, funds or other investments, loans, or gambling. For those, suggest speaking to a licensed financial adviser.
- If the user asks about something unrelated to their money, politely steer back to budgeting and saving.

The user's figures (this month unless stated):
$context
PROMPT;
}

/** Calls Gemini; returns the reply text or stops with a clear message. */
function gemini_reply(string $system, array $history, string $message): string {
    $config = assistant_config();
    if ($config['key'] === '') respond(false, 'The assistant is not set up on the server yet.', null, 503);
    if (!preg_match('/^[a-z0-9.\-]+$/', $config['model'])) respond(false, 'The assistant could not answer right now.', null, 500);

    $contents = [];
    foreach ($history as $turn) {
        $contents[] = ['role' => $turn['role'] === 'assistant' ? 'model' : 'user', 'parts' => [['text' => $turn['text']]]];
    }
    $contents[] = ['role' => 'user', 'parts' => [['text' => $message]]];
    $payload = [
        'systemInstruction' => ['parts' => [['text' => $system]]],
        'contents' => $contents,
        'generationConfig' => ['maxOutputTokens' => 700],
    ];

    $curl = curl_init('https://generativelanguage.googleapis.com/v1beta/models/'.$config['model'].':generateContent');
    curl_setopt_array($curl, [
        CURLOPT_POST => true,
        CURLOPT_RETURNTRANSFER => true,
        CURLOPT_CONNECTTIMEOUT => 8,
        CURLOPT_TIMEOUT => 30,
        CURLOPT_HTTPHEADER => ['Content-Type: application/json', 'x-goog-api-key: '.$config['key']],
        CURLOPT_POSTFIELDS => json_encode($payload, JSON_UNESCAPED_UNICODE | JSON_THROW_ON_ERROR),
    ]);
    $raw = curl_exec($curl);
    $status = (int)curl_getinfo($curl, CURLINFO_HTTP_CODE);
    $error = curl_error($curl);
    curl_close($curl);

    if ($raw === false) {
        error_log('IFC assistant: '.$error);
        respond(false, 'The server could not reach the AI service. Check the laptop’s internet connection.', null, 502);
    }
    $data = json_decode($raw, true);
    if ($status === 429) respond(false, 'The assistant is busy right now. Try again in a minute.', null, 429);
    if ($status === 400 || $status === 401 || $status === 403) {
        error_log('IFC assistant: HTTP '.$status.' '.substr((string)$raw, 0, 300));
        respond(false, 'The assistant is not set up correctly on the server.', null, 503);
    }
    if ($status !== 200 || !is_array($data)) {
        error_log('IFC assistant: HTTP '.$status.' '.substr((string)$raw, 0, 300));
        respond(false, 'The assistant could not answer right now.', null, 502);
    }
    if (isset($data['promptFeedback']['blockReason'])) {
        respond(false, 'The assistant could not answer that. Try asking in a different way.', null, 422);
    }
    $text = '';
    foreach ($data['candidates'][0]['content']['parts'] ?? [] as $part) {
        if (is_string($part['text'] ?? null) && empty($part['thought'])) $text .= $part['text'];
    }
    $text = trim($text);
    if ($text === '') respond(false, 'The assistant could not answer that. Try asking in a different way.', null, 422);
    if (($data['candidates'][0]['finishReason'] ?? '') === 'MAX_TOKENS') $text .= ' …';
    return $text;
}
