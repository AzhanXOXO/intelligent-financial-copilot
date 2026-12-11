<?php
// Copy this file to config/mail.php to turn on email verification (OTP).
// Without config/mail.php new accounts are verified at once (no email sent).
//
// Gmail: turn on 2-Step Verification for the Google account, then create an
// App password at https://myaccount.google.com/apppasswords and paste its
// 16 letters below. Never use the normal Gmail password here.
return [
    'host' => 'smtp.gmail.com',
    'port' => 587,                 // STARTTLS
    'username' => 'yourname@gmail.com',
    'password' => '',              // 16-letter App password
    'from_name' => 'Intelligent Financial Copilot',
];
