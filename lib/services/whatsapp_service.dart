import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/utils/phone_utils.dart';

class WhatsAppTemplate {
  final String key;
  final String title;
  final String description;
  final String body;

  const WhatsAppTemplate({
    required this.key,
    required this.title,
    required this.description,
    required this.body,
  });
}

/// Zero-cost WhatsApp message composer using official Android share sheet / wa.me URL.
/// Never claims a message was sent automatically — requires explicit user confirmation!
class WhatsAppService {
  WhatsAppService._();

  static const List<WhatsAppTemplate> templates = [
    WhatsAppTemplate(
      key: 'session_reminder',
      title: 'تذكير بموعد الحلقة',
      description: 'تذكير ولي الأمر أو الطالب بموعد الحلقة ورابط الاجتماع',
      body: 'السلام عليكم ورحمة الله وبركاته 🌿\n'
          'نذكّركم بموعد حلقة القرآن الكريم للطالب/ة: {اسم الطالب}\n'
          '• المحفظ: {اسم المحفظ}\n'
          '• الموعد: {موعد الحلقة}\n'
          '• رابط الاجتماع: {رابط الاجتماع}\n'
          'نسأل الله له التوفيق والسداد، وننتظركم في الموعد بإذن الله.',
    ),
    WhatsAppTemplate(
      key: 'absence_notice',
      title: 'الإبلاغ عن الغياب',
      description: 'رسالة مهذبة لولي الأمر لإبلاغه بغياب الطالب',
      body: 'السلام عليكم ورحمة الله وبركاته\n'
          'نود إعلامكم بغياب الطالب/ة: {اسم الطالب} عن حلقة اليوم ({موعد الحلقة}) مع المحفظ: {اسم المحفظ}.\n'
          'نرجو أن يكون بخير، ونسعد بتواصلكم للاطمئنان وتنسيق التعويض إن لزم الأمر.\n'
          'بارك الله فيكم وجزاكم خيرًا.',
    ),
    WhatsAppTemplate(
      key: 'session_report',
      title: 'تقرير الحصة اليومي',
      description: 'ملخص الحفظ الجديد والمراجعة والتقييم والواجب',
      body: 'السلام عليكم ورحمة الله وبركاته 📖\n'
          'تقرير حصة اليوم للطالب/ة: {اسم الطالب}\n'
          '• المحفظ: {اسم المحفظ}\n'
          '• الحفظ الجديد: {الحفظ الجديد}\n'
          '• المراجعة: {المراجعة}\n'
          '• التقييم: {التقييم}\n'
          '• الواجب القادم: {الواجب}\n'
          '• ملاحظات: {ملاحظات}\n'
          'نفخر باجتهاده ونسأل الله أن يجعله من أهل القرآن.',
    ),
    WhatsAppTemplate(
      key: 'monthly_report',
      title: 'ملخص التقرير الشهري',
      description: 'رسالة مرفقة بالتقرير الشهري لولي الأمر',
      body: 'السلام عليكم ورحمة الله وبركاته 🌟\n'
          'مرفق لكم ملخص التقرير الشهري للطالب/ة: {اسم الطالب}\n'
          '• المحفظ: {اسم المحفظ}\n'
          '• نسبة الالتزام والحضور: {نسبة الحضور}\n'
          '• مقدار الحفظ الجديد: {الحفظ الجديد}\n'
          '• مقدار المراجعة: {المراجعة}\n'
          '• متوسط التقييم: {التقييم}\n'
          '• توصية الشهر القادم: {ملاحظات}\n'
          'جزاكم الله خيرًا على متابعتكم الكريمة.',
    ),
    WhatsAppTemplate(
      key: 'encouragement_child',
      title: 'رسالة تشجيعية للأطفال',
      description: 'تحفيز لطيف ومناسب للأطفال',
      body: 'ما شاء الله تبارك الله يا بطل القرآن {اسم الطالب}! ⭐\n'
          'أبدعت اليوم في حلقتك مع {اسم المحفظ}، وخاصة في: {الحفظ الجديد}.\n'
          'استمر في المراجعة بهمة عالية، فلك في كل حرف حسنة بإذن الله! 🎉\n'
          'نفتخر بك كثيرًا ❤️',
    ),
    WhatsAppTemplate(
      key: 'encouragement_adult',
      title: 'رسالة تشجيعية للكبار',
      description: 'تحفيز رصين ومناسب لطلاب حلقات الكبار',
      body: 'السلام عليكم ورحمة الله وبركاته\n'
          'بارك الله في همتكم ومواظبتكم أخي/أختي {اسم الطالب} 🌿\n'
          'سررت جدًا بإنجازكم الأخير ({الحفظ الجديد}) مع {اسم المحفظ}.\n'
          'قال ﷺ: «خيركم من تعلم القرآن وعلمه»، نسأل الله لكم الثبات والقبول والفتح المبين.',
    ),
  ];

  static String renderTemplate(String template, Map<String, String> variables) {
    var result = template;
    variables.forEach((key, value) {
      result = result.replaceAll('{$key}', value.isEmpty ? 'غير محدد' : value);
    });
    return result;
  }

  /// Launches official WhatsApp deep link (`https://wa.me/...`) if phone is available,
  /// otherwise falls back to official Android share sheet.
  static Future<bool> openWhatsAppChat({
    required String rawPhone,
    required String message,
  }) async {
    final normalized = PhoneUtils.normalizeForWhatsApp(rawPhone);
    final encodedText = Uri.encodeComponent(message);
    final uri = normalized.isNotEmpty
        ? Uri.parse('https://wa.me/$normalized?text=$encodedText')
        : Uri.parse('https://wa.me/?text=$encodedText');

    try {
      final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (launched) return true;
    } catch (_) {}

    // Fallback to Android system share sheet
    await shareTextViaSheet(message, subject: 'رسالة متابعة من رفيق القرآن');
    return false;
  }

  static Future<void> shareTextViaSheet(String message, {String? subject}) async {
    await Share.share(message, subject: subject);
  }
}
