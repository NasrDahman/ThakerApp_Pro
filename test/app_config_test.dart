import 'package:flutter_test/flutter_test.dart';
import 'package:thaker_pro/core/app_config.dart';

void main() {
  test('AI config is empty when no gateway is supplied at compile time', () {
    expect(AppConfig.aiConfigured, isFalse);
    expect(AppConfig.aiEndpoints, isEmpty);
  });
}
