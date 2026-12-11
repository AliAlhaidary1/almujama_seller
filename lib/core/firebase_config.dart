import 'package:firebase_core/firebase_core.dart';

/// إعدادات Firebase لتطبيق بائع Almujama.
///
/// لاستقبال الإشعارات والتطبيق **مغلق تماماً** يلزم سطر واحد فقط:
/// 1) Firebase Console ← مشروع Almujama (المعرّف التقني: almujama-9183f)
///    ← Add app ← Android.
/// 2) سجّل package name: `com.sreamart.sreamart_seller`.
/// 3) انسخ قيمة appId التي تظهر بشكل `1:438913630817:android:XXXXXXXX`
///    والصقها في [androidAppId] أدناه ثم أعد بناء التطبيق.
///
/// تتطابق هذه القيم مع `android/app/google-services.json`، وتُحفظ نسخة
/// في التخزين المحلي لتعمل حتى في
/// عزلة الخلفية (التطبيق مقتول) قبل أي تسجيل دخول.
class FirebaseConfig {
  static const String apiKey = 'AIzaSyCTRiPEpnEIibKrSsiqfJqKVXhLOp3EMOk';

  /// Web appId (للباكند/الويب — لا يعمل على أندرويد).
  static const String appId = '1:438913630817:web:2894d9103a14e2af686020';

  /// Android appId المسجل للحزمة com.sreamart.sreamart_seller.
  static const String androidAppId =
      '1:438913630817:android:15d299f93c9dd583686020';

  static const String messagingSenderId = '438913630817';
  static const String projectId = 'almujama-9183f';
  static const String storageBucket = 'almujama-9183f.firebasestorage.app';
  static const String authDomain = 'almujama-9183f.firebaseapp.com';

  /// الـ appId الفعّال على أندرويد: الخاص بالأندرويد إن وُجد.
  static String get effectiveAppId =>
      androidAppId.isNotEmpty ? androidAppId : '';

  static bool get isConfigured =>
      apiKey.isNotEmpty &&
      effectiveAppId.isNotEmpty &&
      messagingSenderId.isNotEmpty &&
      projectId.isNotEmpty;

  static FirebaseOptions get options => FirebaseOptions(
    apiKey: apiKey,
    appId: effectiveAppId,
    messagingSenderId: messagingSenderId,
    projectId: projectId,
    storageBucket: storageBucket,
    authDomain: authDomain,
  );

  static Map<String, String> toCacheMap() => {
    'apiKey': apiKey,
    'appId': effectiveAppId,
    'messagingSenderId': messagingSenderId,
    'projectId': projectId,
    'storageBucket': storageBucket,
    'authDomain': authDomain,
  };
}
