abstract final class ApiConfig {
  static const baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.206.12.68/intelligent_financial_copilot_api/',
  );
}
