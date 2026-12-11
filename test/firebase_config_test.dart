import 'package:flutter_test/flutter_test.dart';
import 'package:sareemart_seller/core/firebase_config.dart';

void main() {
  test('seller Firebase configuration targets Almujama project', () {
    expect(FirebaseConfig.projectId, 'almujama-9183f');
    expect(FirebaseConfig.messagingSenderId, '438913630817');
    expect(
      FirebaseConfig.effectiveAppId,
      '1:438913630817:android:15d299f93c9dd583686020',
    );
  });
}
