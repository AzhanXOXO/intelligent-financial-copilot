<?php
declare(strict_types=1);
// Currency-to-region mapping is authoritative for account profile writes.
const SUPPORTED_CURRENCIES = [
    'PKR'=>'PK', 'USD'=>'US', 'GBP'=>'GB', 'EUR'=>'EU',
    'AED'=>'AE', 'SAR'=>'SA', 'QAR'=>'QA', 'KWD'=>'KW',
    'CAD'=>'CA', 'AUD'=>'AU', 'INR'=>'IN', 'CNY'=>'CN',
    'JPY'=>'JP', 'TRY'=>'TR'
];
function currency_code(mixed $value): string {
    if (!is_string($value)) respond(false,'Choose a supported currency',null,400);
    $code=strtoupper(trim($value));
    if (!isset(SUPPORTED_CURRENCIES[$code])) respond(false,'Choose a supported currency',null,400);
    return $code;
}
