import 'package:flutter_test/flutter_test.dart';
import 'package:koda_native/services/connect_service.dart';

void main() {
  test('Connect permits canonical private IPv4 addresses only', () {
    for (final ip in ['10.0.0.1', '172.16.0.1', '172.31.255.255', '192.168.1.1']) {
      expect(KodaConnectService.isPrivate(ip), isTrue, reason: ip);
    }
    for (final ip in ['127.0.0.1', '8.8.8.8', '172.15.0.1', '172.32.0.1', '192.169.0.1', '192.168.0.256', '::1', 'localhost', '192.168.01.1', '192.168.+1.1', '192.168.1.1/path']) {
      expect(KodaConnectService.isPrivate(ip), isFalse, reason: ip);
    }
  });
  test('Connect rejects public hosts and malformed codes before networking', () async {
    await expectLater(KodaConnectService.remote('8.8.8.8:80', '0123456789abcdef'), throwsFormatException);
    await expectLater(KodaConnectService.remote('192.168.1.2:80', 'abc'), throwsFormatException);
    await expectLater(KodaConnectService.remote('192.168.1.2:99999', '0123456789abcdef'), throwsFormatException);
  });
}
