import 'package:civiclens/core/network/network_info_impl.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockConnectivity extends Mock implements Connectivity {}

void main() {
  late _MockConnectivity connectivity;
  late NetworkInfoImpl networkInfo;

  setUp(() {
    connectivity = _MockConnectivity();
    networkInfo = NetworkInfoImpl(connectivity);
  });

  group('NetworkInfoImpl', () {
    test('returns true when wifi or mobile connection is available', () async {
      when(() => connectivity.checkConnectivity())
          .thenAnswer((_) async => [ConnectivityResult.mobile]);

      expect(await networkInfo.isConnected, isTrue);
    });

    test(
      'returns false when only ConnectivityResult.none is returned',
      () async {
        when(() => connectivity.checkConnectivity())
            .thenAnswer((_) async => [ConnectivityResult.none]);

        expect(await networkInfo.isConnected, isFalse);
      },
    );
  });
}
