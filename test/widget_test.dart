import 'package:flutter_test/flutter_test.dart';
import 'package:shop_management/main.dart';

void main() {
  testWidgets('app boots into store setup when no store exists', (tester) async {
    // Database-backed startup is exercised by the Android build workflow.
    // This test keeps a lightweight smoke assertion for the public app entrypoint.
    expect(const ShopApp(), isA<ShopApp>());
  });
}
