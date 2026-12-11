<?php
declare(strict_types=1);
require_once __DIR__.'/mailer.php';

const CODE_MINUTES = 10;      // a code works for 10 minutes
const CODE_ATTEMPTS = 5;      // wrong tries before a new code is needed
const RESEND_SECONDS = 60;    // wait between emails
const SENDS_PER_HOUR = 5;     // emails per account per hour

function verification_enabled(): bool {
    return mail_config() !== null;
}

/**
 * Creates a new 6-digit code for the user and emails it.
 * Returns null when sent, or a message saying why not.
 */
function send_verification_code(array $user): ?string {
    $id = (int)$user['id'];
    $row = query('SELECT TIMESTAMPDIFF(SECOND,sent_at,UTC_TIMESTAMP()) AS since_sent,'
        .' TIMESTAMPDIFF(SECOND,window_started_at,UTC_TIMESTAMP()) AS since_window, sends_in_window'
        .' FROM email_codes WHERE user_id=?', [$id])->fetch();
    if ($row && (int)$row['since_sent'] < RESEND_SECONDS) {
        return 'Please wait a minute before asking for another code.';
    }
    $newWindow = !$row || (int)$row['since_window'] >= 3600;
    if (!$newWindow && (int)$row['sends_in_window'] >= SENDS_PER_HOUR) {
        return 'Too many codes were requested. Try again in an hour.';
    }

    $code = str_pad((string)random_int(0, 999999), 6, '0', STR_PAD_LEFT);
    query('INSERT INTO email_codes(user_id,code_hash,expires_at,attempts,sent_at,window_started_at,sends_in_window)'
        .' VALUES(?,?,DATE_ADD(UTC_TIMESTAMP(),INTERVAL '.CODE_MINUTES.' MINUTE),0,UTC_TIMESTAMP(),UTC_TIMESTAMP(),1)'
        .' ON DUPLICATE KEY UPDATE code_hash=VALUES(code_hash),expires_at=VALUES(expires_at),attempts=0,sent_at=VALUES(sent_at),'
        .($newWindow ? 'window_started_at=VALUES(window_started_at),sends_in_window=1'
            : 'sends_in_window=sends_in_window+1'),
        [$id, password_hash($code, PASSWORD_DEFAULT)]);

    $name = htmlspecialchars((string)$user['full_name'], ENT_QUOTES, 'UTF-8');
    $text = "Hi {$user['full_name']},\n\nYour Intelligent Financial Copilot verification code is: $code\n\n"
        .'It expires in '.CODE_MINUTES." minutes. If you did not create an account, ignore this email.\n";
    $html = '<div style="font-family:Arial,sans-serif;max-width:440px;margin:auto;padding:24px;color:#23233a">'
        .'<h2 style="color:#5b4cdb;margin:0 0 12px">Verify your email</h2>'
        ."<p>Hi $name,</p><p>Enter this code in the Intelligent Financial Copilot app:</p>"
        .'<p style="font-size:34px;font-weight:bold;letter-spacing:8px;background:#f1f0fb;border-radius:12px;'
        .'padding:14px 0;text-align:center;margin:18px 0">'.$code.'</p>'
        .'<p style="color:#666;font-size:13px">It expires in '.CODE_MINUTES.' minutes. '
        .'If you did not create an account, you can ignore this email.</p></div>';
    if (!send_mail((string)$user['email'], "Your verification code: $code", $text, $html)) {
        // Let the user ask again at once; the failed email does not count.
        query('UPDATE email_codes SET sent_at=DATE_SUB(UTC_TIMESTAMP(),INTERVAL 1 HOUR) WHERE user_id=?', [$id]);
        return 'The verification email could not be sent. Please try again.';
    }
    return null;
}

/** Response for an account that still has to enter its code. */
function verification_required(array $user, string $message, int $status): never {
    respond(false, $message, ['verification_required' => true, 'email' => $user['email']], $status);
}
