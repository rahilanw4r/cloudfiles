import 'package:cloudfiles/transfers/transfer_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('friendlyTransferError', () {
    test('translates FLOOD_WAIT with seconds into calm message', () {
      final msg = friendlyTransferError('FLOOD_WAIT_45');
      expect(msg, contains('45 seconds'));
      expect(msg, contains('temporarily limiting uploads'));
      expect(msg, isNot(contains('FLOOD_WAIT')));
    });

    test('translates FLOOD_WAIT with minutes cleanly', () {
      final msg = friendlyTransferError('Telegram error FLOOD_WAIT 125');
      expect(msg, contains('3 minutes'));
    });

    test('translates timeout and network errors', () {
      expect(
        friendlyTransferError('SocketException: Failed host lookup'),
        contains('internet connection'),
      );
      expect(
        friendlyTransferError('Request timed out'),
        contains('timed out'),
      );
    });

    test('translates disk full and auth errors', () {
      expect(
        friendlyTransferError('ENOSPC: no space left on device'),
        contains('free storage'),
      );
      expect(
        friendlyTransferError('AUTH_KEY_UNREGISTERED'),
        contains('reconnected in Settings'),
      );
    });

    test('falls back safely for unknown or empty errors', () {
      expect(
        friendlyTransferError(null),
        contains('Retry'),
      );
      expect(
        friendlyTransferError('unexpected_tdlib_code_999'),
        contains('Transfer interrupted'),
      );
    });
  });
}
