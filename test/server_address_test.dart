import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intelligent_financial_copilot/core/api/api_client.dart';
import 'package:intelligent_financial_copilot/core/api/api_config.dart';
import 'package:intelligent_financial_copilot/core/api/server_address.dart';
import 'package:intelligent_financial_copilot/core/services/finance_repository.dart';
import 'package:intelligent_financial_copilot/state/finance_store.dart';

class MemoryServerStore implements ServerAddressStore {
  MemoryServerStore([this.value]);
  String? value;
  @override
  Future<String?> read() async => value;
  @override
  Future<void> write(String url) async => value = url;
  @override
  Future<void> clear() async => value = null;
}

class MemoryVault implements TokenVault {
  String? token;
  @override
  Future<String?> read() async => token;
  @override
  Future<void> write(String token) async => this.token = token;
  @override
  Future<void> clear() async => token = null;
}

void main() {
  test('normalizes a bare IP, a port, and full URLs', () {
    const api = 'intelligent_financial_copilot_api';
    expect(normalizeServerAddress('10.206.12.68'), 'http://10.206.12.68/$api/');
    expect(
      normalizeServerAddress(' 192.168.1.5:8080 '),
      'http://192.168.1.5:8080/$api/',
    );
    expect(
      normalizeServerAddress('http://192.168.1.5/custom_api'),
      'http://192.168.1.5/custom_api/',
    );
    expect(
      normalizeServerAddress('https://staging.example.test/'),
      'https://staging.example.test/$api/',
    );
  });

  test('rejects empty or invalid addresses', () {
    for (final bad in ['', '   ', 'ftp://1.2.3.4', 'http://', 'a b']) {
      expect(normalizeServerAddress(bad), isNull, reason: bad);
    }
  });

  test('labels show the host, plus a non-default port', () {
    expect(serverLabel('http://10.0.0.2/x/'), '10.0.0.2');
    expect(serverLabel('http://10.0.0.2:8080/x/'), '10.0.0.2:8080');
  });

  test('saved address is applied on restore and can be reset', () async {
    final hosts = <String>[];
    final api = ApiClient(
      client: MockClient((request) async {
        hosts.add(request.url.host);
        return http.Response(
          jsonEncode({'success': true, 'message': 'OK', 'data': null}),
          200,
        );
      }),
    );
    final servers = MemoryServerStore('10.1.2.3');
    final store = FinanceStore(
      repository: FinanceRepository(
        api: api,
        vault: MemoryVault()..token = null,
        serverStore: servers,
      ),
    );
    addTearDown(store.dispose);

    expect(store.usingDefaultServer, isTrue);
    expect(await store.restoreSession(), isFalse); // no token saved
    expect(serverLabel(store.serverAddress), '10.1.2.3');
    expect(store.usingDefaultServer, isFalse);

    await store.setServerAddress(normalizeServerAddress('10.9.9.9'));
    expect(servers.value, 'http://10.9.9.9/intelligent_financial_copilot_api/');
    await api.request('health.php');
    expect(hosts.last, '10.9.9.9');

    await store.setServerAddress(null);
    expect(servers.value, isNull);
    expect(store.usingDefaultServer, isTrue);
    expect(serverLabel(store.serverAddress), serverLabel(ApiConfig.baseUrl));
  });
}
