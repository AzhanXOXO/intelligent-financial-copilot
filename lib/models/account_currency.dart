/// Account display/base currency. Ledger precision remains two decimal places.
class AccountCurrency {
  const AccountCurrency(
    this.code,
    this.name,
    this.country,
    this.countryCode,
    this.symbol, {
    this.spaceAfterSymbol = false,
    this.displayDecimals = 2,
  });
  final String code;
  final String name;
  final String country;
  final String countryCode;
  final String symbol;
  final bool spaceAfterSymbol;
  final int displayDecimals;
  String get prefix => '$symbol${spaceAfterSymbol ? ' ' : ''}';

  static const pkr = AccountCurrency(
    'PKR',
    'Pakistani Rupee',
    'Pakistan',
    'PK',
    'Rs.',
    spaceAfterSymbol: true,
  );
  static const supported = [
    pkr,
    AccountCurrency('USD', 'US Dollar', 'United States', 'US', r'$'),
    AccountCurrency('GBP', 'British Pound', 'United Kingdom', 'GB', '£'),
    AccountCurrency('EUR', 'Euro', 'European Union / Eurozone', 'EU', '€'),
    AccountCurrency(
      'AED',
      'UAE Dirham',
      'United Arab Emirates',
      'AE',
      'AED',
      spaceAfterSymbol: true,
    ),
    AccountCurrency(
      'SAR',
      'Saudi Riyal',
      'Saudi Arabia',
      'SA',
      'SAR',
      spaceAfterSymbol: true,
    ),
    AccountCurrency(
      'QAR',
      'Qatari Riyal',
      'Qatar',
      'QA',
      'QAR',
      spaceAfterSymbol: true,
    ),
    AccountCurrency(
      'KWD',
      'Kuwaiti Dinar',
      'Kuwait',
      'KW',
      'KWD',
      spaceAfterSymbol: true,
      displayDecimals: 3,
    ),
    AccountCurrency('CAD', 'Canadian Dollar', 'Canada', 'CA', r'C$'),
    AccountCurrency('AUD', 'Australian Dollar', 'Australia', 'AU', r'A$'),
    AccountCurrency('INR', 'Indian Rupee', 'India', 'IN', '₹'),
    AccountCurrency('CNY', 'Chinese Yuan', 'China', 'CN', '¥'),
    AccountCurrency(
      'JPY',
      'Japanese Yen',
      'Japan',
      'JP',
      '¥',
      displayDecimals: 0,
    ),
    AccountCurrency('TRY', 'Turkish Lira', 'Turkey', 'TR', '₺'),
  ];

  /// Legacy or absent preferences always fall back to Pakistan.
  static AccountCurrency fromCode(String? code) => supported.firstWhere(
    (currency) => currency.code == code?.toUpperCase(),
    orElse: () => pkr,
  );
}
