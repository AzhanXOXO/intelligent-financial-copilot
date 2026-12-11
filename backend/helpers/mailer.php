<?php
declare(strict_types=1);

/** SMTP settings from config/mail.php, or null when email is not set up. */
function mail_config(): ?array {
    $file = __DIR__.'/../config/mail.php';
    if (!is_file($file)) return null;
    $config = require $file;
    if (!is_array($config) || trim((string)($config['username'] ?? '')) === ''
        || trim((string)($config['password'] ?? '')) === '') return null;
    return [
        'host' => (string)($config['host'] ?? 'smtp.gmail.com'),
        'port' => (int)($config['port'] ?? 587),
        'username' => trim((string)$config['username']),
        'password' => str_replace(' ', '', (string)$config['password']),
        'from_name' => (string)($config['from_name'] ?? 'Intelligent Financial Copilot'),
    ];
}

/**
 * Sends one email over SMTP with STARTTLS and AUTH LOGIN (enough for Gmail).
 * Returns false and logs the reason if it could not be sent.
 */
function send_mail(string $to, string $subject, string $text, string $html): bool {
    $config = mail_config();
    if ($config === null) return false;
    $socket = @stream_socket_client('tcp://'.$config['host'].':'.$config['port'], $errno, $error, 10);
    if (!$socket) { error_log("IFC mail: connect failed: $error"); return false; }
    stream_set_timeout($socket, 15);

    $read = function () use ($socket): string {
        $reply = '';
        while (($line = fgets($socket, 1024)) !== false) {
            $reply .= $line;
            if (strlen($line) < 4 || $line[3] === ' ') break;
        }
        return $reply;
    };
    $step = function (?string $command, int $expect) use ($socket, $read): bool {
        if ($command !== null) fwrite($socket, $command."\r\n");
        $reply = $read();
        if ((int)substr($reply, 0, 3) !== $expect) {
            error_log('IFC mail: '.(str_starts_with((string)$command, 'AUTH') || $expect === 235 ? '(auth)' : (string)$command)
                .' -> '.trim($reply));
            return false;
        }
        return true;
    };

    $from = $config['username'];
    $name = '=?UTF-8?B?'.base64_encode($config['from_name']).'?=';
    $boundary = 'ifc'.bin2hex(random_bytes(8));
    $message = implode("\r\n", [
        'From: '.$name.' <'.$from.'>',
        'To: <'.$to.'>',
        'Subject: =?UTF-8?B?'.base64_encode($subject).'?=',
        'Date: '.date(DATE_RFC2822),
        'Message-ID: <'.bin2hex(random_bytes(12)).'@'.substr(strrchr($from, '@'), 1).'>',
        'MIME-Version: 1.0',
        'Content-Type: multipart/alternative; boundary="'.$boundary.'"',
        '',
        '--'.$boundary,
        'Content-Type: text/plain; charset=UTF-8',
        'Content-Transfer-Encoding: base64',
        '',
        chunk_split(base64_encode($text)),
        '--'.$boundary,
        'Content-Type: text/html; charset=UTF-8',
        'Content-Transfer-Encoding: base64',
        '',
        chunk_split(base64_encode($html)),
        '--'.$boundary.'--',
        '',
    ]);

    $host = gethostname() ?: 'localhost';
    $ok = $step(null, 220) && $step("EHLO $host", 250) && $step('STARTTLS', 220)
        && stream_socket_enable_crypto($socket, true, STREAM_CRYPTO_METHOD_TLSv1_2_CLIENT | STREAM_CRYPTO_METHOD_TLSv1_3_CLIENT)
        && $step("EHLO $host", 250)
        && $step('AUTH LOGIN', 334) && $step(base64_encode($config['username']), 334)
        && $step(base64_encode($config['password']), 235)
        && $step("MAIL FROM:<$from>", 250) && $step("RCPT TO:<$to>", 250)
        && $step('DATA', 354)
        // Dot-stuffing: a line starting with "." gets a second dot.
        && $step(preg_replace('/^\./m', '..', $message)."\r\n.", 250);
    @fwrite($socket, "QUIT\r\n");
    fclose($socket);
    return $ok;
}
