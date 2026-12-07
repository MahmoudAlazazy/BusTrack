import 'package:flutter/material.dart';

import '../../../core/localization/app_localizations.dart';

class LegalPage extends StatelessWidget {
  const LegalPage({super.key, required this.type});
  final LegalType type;

  bool get isPrivacy => type == LegalType.privacy;

  @override
  Widget build(BuildContext context) {
    final title = isPrivacy ? context.l10n.get('privacy') : context.l10n.get('terms');
    final sections = isPrivacy ? _privacySections : _termsSections;
    return Scaffold(
        backgroundColor: Theme.of(context).brightness == Brightness.dark
            ? Colors.black
            : Theme.of(context).scaffoldBackgroundColor,
        appBar: AppBar(
          title: Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          centerTitle: true,
          backgroundColor: Colors.transparent,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          child: SizedBox(
            width: double.infinity,
            height: MediaQuery.of(context).size.height * .82,
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 26, 20, 24),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(
                  color: Theme.of(context).colorScheme.outlineVariant,
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: .08),
                    blurRadius: 24,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Icon(
                      isPrivacy
                          ? Icons.shield_outlined
                          : Icons.article_outlined,
                      color: const Color(0xFFFF6500),
                      size: 54,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Center(
                    child: Text(
                      title,
                      style: const TextStyle(
                        color: Color(0xFFFF6500),
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Center(
                    child: Text(
                      context.l10n.get('lastUpdated'),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Divider(color: Theme.of(context).colorScheme.outlineVariant),
                  const SizedBox(height: 18),
                  Expanded(
                    child: ListView.builder(
                      padding: EdgeInsets.zero,
                      physics: const BouncingScrollPhysics(),
                      itemCount: sections.length,
                      itemBuilder: (context, index) {
                        final section = sections[index];
                        return _Section(title: context.l10n.text(section.$1), body: context.l10n.text(section.$2));
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
    );
  }
}

enum LegalType { terms, privacy }

// ignore: unused_element
class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.title, required this.icon});
  final String title;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Color(0xFF182528), Color(0xFF2F4B45)],
      ),
      borderRadius: BorderRadius.circular(26),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: .12),
          blurRadius: 18,
          offset: const Offset(0, 8),
        ),
      ],
    ),
    child: Row(
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFD5B56A).withValues(alpha: .18),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: const Color(0xFFE7C980), size: 30),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 21,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    ),
  );
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.body});
  final String title;
  final String body;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 5, left: 10),
          child: Icon(Icons.circle, color: Color(0xFFFF6500), size: 9),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Color(0xFFFF6500),
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                body,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  height: 1.65,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

const _termsSections = <(String, String)>[
  (
    'مرحباً بك في تـوصيلة',
    'باستخدامك للتطبيق، فإنك توافق على الالتزام بهذه الشروط. صُمم تـوصيلة لمساعدتك على الوصول إلى وسائل النقل بسهولة وأمان.',
  ),
  (
    'استخدام التطبيق',
    'يجب تقديم معلومات صحيحة عند إنشاء الحساب. أنت مسؤول عن الحفاظ على سرية بيانات الدخول، وعن كل نشاط يتم من خلال حسابك.',
  ),
  (
    'الخدمة والمسؤولية',
    'نعمل على تقديم معلومات دقيقة عن الرحلات والمركبات، وقد تتغير مواعيد الوصول بسبب ظروف الطريق أو عوامل خارجة عن إرادتنا.',
  ),
  (
    'السلوك المقبول',
    'يُرجى استخدام التطبيق باحترام وعدم إساءة استخدام الخدمات أو محاولة الوصول غير المصرح به إلى بيانات المستخدمين أو النظام.',
  ),
  (
    'التحديثات والتواصل',
    'قد نحدّث هذه الشروط من وقت لآخر. استمرارك في استخدام التطبيق بعد نشر التحديث يعني موافقتك على النسخة الجديدة.',
  ),
];

const _privacySections = <(String, String)>[
  (
    'ما البيانات التي نجمعها؟',
    'نجمع البيانات اللازمة لتشغيل الخدمة، مثل الاسم ورقم الهاتف والموقع الجغرافي عند تفعيل إذن الموقع، بالإضافة إلى بيانات الاستخدام الأساسية.',
  ),
  (
    'كيف نستخدم بياناتك؟',
    'نستخدم بياناتك لعرض المركبات القريبة، تحسين تجربة التنقل، تأكيد الطلبات، والتواصل معك بشأن الخدمة. لا نبيع بياناتك الشخصية.',
  ),
  (
    'حماية بياناتك',
    'نستخدم إجراءات تقنية وتنظيمية مناسبة لحماية معلوماتك من الوصول أو التعديل أو الإفصاح غير المصرح به.',
  ),
  (
    'أذونات الموقع',
    'يُستخدم الموقع فقط لمساعدتك في العثور على الحافلات القريبة وتحديد نقطة الانطلاق. يمكنك إيقاف الإذن من إعدادات جهازك في أي وقت.',
  ),
  (
    'حقوقك',
    'يمكنك طلب مراجعة بياناتك أو تعديلها أو حذف حسابك. للاستفسارات المتعلقة بالخصوصية، تواصل معنا من خلال مركز الدعم.',
  ),
];
