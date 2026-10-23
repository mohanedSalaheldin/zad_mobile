import 'package:flutter/foundation.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ReviewService {
  static final InAppReview _inAppReview = InAppReview.instance;
  static const String _keySuccessfulActions = 'successful_actions';
  static const String _keyHasReviewed = 'has_reviewed';

  /// يُستدعى تلقائياً بعد إتمام الطالب عمليات ناجحة (تنزيل درس، فتح كتاب...)
  /// تظهر نافذة التقييم المباشرة داخل التطبيق إذا كانت متاحة،
  /// وإلا تفتح صفحة التطبيق في المتجر كـ Fallback.
  static Future<void> triggerInAppReview() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      int actionCount = (prefs.getInt(_keySuccessfulActions) ?? 0) + 1;
      await prefs.setInt(_keySuccessfulActions, actionCount);

      bool hasReviewed = prefs.getBool(_keyHasReviewed) ?? false;
      debugPrint('ReviewService: Action count = $actionCount, hasReviewed = $hasReviewed');

      if (actionCount >= 3 && !hasReviewed) {
        await _requestOrFallback(markAsReviewed: true);
      }
    } catch (e) {
      debugPrint('ReviewService error: $e');
    }
  }

  /// يُستدعى عند الضغط المباشر على زر التقييم من الإعدادات.
  /// يحاول عرض نافذة التقييم الداخلي أولاً، وعند عدم توفرها يفتح المتجر مباشرةً.
  static Future<void> requestInAppReviewDirectly() async {
    try {
      await _requestOrFallback(markAsReviewed: true);
    } catch (e) {
      debugPrint('ReviewService direct request error: $e');
    }
  }

  /// المنطق الموحد: يحاول In-App Review أولاً، ثم يفتح صفحة المتجر كـ Fallback.
  static Future<void> _requestOrFallback({bool markAsReviewed = false}) async {
    final bool available = await _inAppReview.isAvailable();
    if (available) {
      // نافذة التقييم الداخلية المباشرة داخل التطبيق (Google Play bottom-sheet)
      await _inAppReview.requestReview();
      debugPrint('ReviewService: In-App Review dialog requested.');
    } else {
      // Fallback: فتح صفحة التطبيق في المتجر مباشرةً ليتمكن المستخدم من التقييم
      debugPrint('ReviewService: In-App Review not available, opening Store Listing.');
      await _inAppReview.openStoreListing();
    }

    if (markAsReviewed) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_keyHasReviewed, true);
    }
  }

  /// إعادة تعيين العداد للتجربة في بيئة التطوير
  static Future<void> resetReviewStateForTesting() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keySuccessfulActions);
    await prefs.remove(_keyHasReviewed);
    debugPrint('ReviewService: Reset for testing.');
  }
}
