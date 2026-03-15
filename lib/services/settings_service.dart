import 'package:shared_preferences/shared_preferences.dart';
import 'api_service.dart';

class SettingsService {
  static const String _logoKey = 'app_logo';
  static const String _messageKey = 'app_message';
  static final ApiService _apiService = ApiService();

  // الشعار الافتراضي
  static const String _defaultLogo =
      'https://drive.google.com/uc?export=view&id=1gv3eNvAeRsFCUpLOP5_C4MBRa356fbDK';

  // الرسالة الافتراضية
  static const String _defaultMessage = 'أهلاً بكم في لوكس بيي';

  // ========== حفظ الشعار ==========
  static Future<void> saveLogo(String logoUrl) async {
    try {
      // 1. حفظ في التخزين المحلي
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_logoKey, logoUrl);

      // 2. جلب الإعدادات الحالية
      final currentSettings = await _apiService.getSettings();
      final currentMessage = currentSettings['message'] ?? _defaultMessage;

      // 3. حفظ في Google Sheets
      await _apiService.updateSettings(logoUrl, currentMessage);

      print('✅ تم حفظ الشعار: $logoUrl');
    } catch (e) {
      print('❌ خطأ في حفظ الشعار: $e');
    }
  }

  // ========== جلب الشعار ==========
  static Future<String> getLogo() async {
    try {
      // 1. جلب من Google Sheets أولاً
      final settings = await _apiService.getSettings();
      if (settings['logo_url']?.isNotEmpty == true) {
        final logoUrl = settings['logo_url']!;
        print('🖼️ جلب الشعار من Google Sheets: $logoUrl');

        // تحديث التخزين المحلي
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_logoKey, logoUrl);

        return logoUrl;
      }
    } catch (e) {
      print('❌ خطأ في جلب الشعار من Google Sheets: $e');
    }

    // 2. جلب من التخزين المحلي
    final prefs = await SharedPreferences.getInstance();
    final localLogo = prefs.getString(_logoKey);
    if (localLogo != null) {
      print('🖼️ جلب الشعار من التخزين المحلي: $localLogo');
      return localLogo;
    }

    // 3. الشعار الافتراضي
    print('🖼️ استخدام الشعار الافتراضي');
    return _defaultLogo;
  }

  // ========== حفظ الرسالة ==========
  static Future<void> saveMessage(String message) async {
    try {
      // 1. حفظ في التخزين المحلي
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_messageKey, message);

      // 2. جلب الإعدادات الحالية
      final currentSettings = await _apiService.getSettings();
      final currentLogo = currentSettings['logo_url'] ?? _defaultLogo;

      // 3. حفظ في Google Sheets
      await _apiService.updateSettings(currentLogo, message);

      print('✅ تم حفظ الرسالة: $message');
    } catch (e) {
      print('❌ خطأ في حفظ الرسالة: $e');
    }
  }

  // ========== جلب الرسالة ==========
  static Future<String> getMessage() async {
    try {
      // 1. جلب من Google Sheets أولاً
      final settings = await _apiService.getSettings();
      if (settings['message']?.isNotEmpty == true) {
        final message = settings['message']!;
        print('💬 جلب الرسالة من Google Sheets: $message');

        // تحديث التخزين المحلي
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_messageKey, message);

        return message;
      }
    } catch (e) {
      print('❌ خطأ في جلب الرسالة من Google Sheets: $e');
    }

    // 2. جلب من التخزين المحلي
    final prefs = await SharedPreferences.getInstance();
    final localMessage = prefs.getString(_messageKey);
    if (localMessage != null) {
      print('💬 جلب الرسالة من التخزين المحلي: $localMessage');
      return localMessage;
    }

    // 3. الرسالة الافتراضية
    print('💬 استخدام الرسالة الافتراضية');
    return _defaultMessage;
  }

  // ========== جلب الإعدادات كاملة ==========
  static Future<Map<String, String>> getSettings() async {
    return await _apiService.getSettings();
  }

  // ========== إعادة تعيين الإعدادات ==========
  static Future<void> resetToDefault() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_logoKey);
      await prefs.remove(_messageKey);

      // حفظ القيم الافتراضية في Google Sheets
      await _apiService.updateSettings(_defaultLogo, _defaultMessage);

      print('✅ تم إعادة تعيين الإعدادات');
    } catch (e) {
      print('❌ خطأ في إعادة تعيين الإعدادات: $e');
    }
  }
}