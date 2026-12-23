import 'package:civiclens/core/config/app_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppConfig.isValidConfig', () {
    test('rejects empty and placeholder values', () {
      expect(AppConfig.isValidConfig(url: '', anonKey: ''), isFalse);
      expect(
        AppConfig.isValidConfig(
          url: 'https://your-project-ref.supabase.co',
          anonKey: 'your-public-anon-key-here',
        ),
        isFalse,
      );
      expect(
        AppConfig.isValidConfig(url: 'not-a-url', anonKey: 'abc123'),
        isFalse,
      );
    });

    test(
      'allows local http only in development and requires https in prod',
      () {
        expect(
          AppConfig.isValidConfig(
            url: 'http://127.0.0.1:54321',
            anonKey: 'local-anon-key',
            env: 'development',
          ),
          isTrue,
        );
        expect(
          AppConfig.isValidConfig(
            url: 'http://127.0.0.1:54321',
            anonKey: 'local-anon-key',
            env: 'production',
          ),
          isFalse,
        );
        expect(
          AppConfig.isValidConfig(
            url: 'https://example.supabase.co',
            anonKey: 'public-anon-placeholder-123',
            env: 'production',
          ),
          isTrue,
        );
      },
    );
  });
}
