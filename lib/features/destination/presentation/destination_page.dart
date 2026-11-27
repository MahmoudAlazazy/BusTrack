import 'package:flutter/material.dart';

import '../../../core/di/app_dependencies.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/bus_map_view.dart';
import '../../transport/domain/entities/bus.dart';
import '../../transport/presentation/bus_details_page.dart';

class DestinationPage extends StatefulWidget {
  const DestinationPage({super.key});

  @override
  State<DestinationPage> createState() => _DestinationState();
}

class _DestinationState extends State<DestinationPage> {
  final controller = AppDependencies.createBusController();

  @override
  void initState() {
    super.initState();
    controller.load();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // الصفحة كلها RTL: أول عنصر في أي Row يبقى يمين
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFFCF6F1),
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // ===== الهيدر: [فراغ يمين] [العنوان] [الجرس شمال] =====
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
                child: Row(
                  children: [
                    const SizedBox(width: 44),
                    const Expanded(
                      child: Text(
                        'اختيار الوجهة',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFFBF2),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: const Color(0xFFFFD45A),
                              width: 1.5,
                            ),
                          ),
                          child: const Icon(
                            Icons.notifications_rounded,
                            color: Color(0xFFFFC83D),
                            size: 24,
                          ),
                        ),
                        Positioned(
                          right: -2,
                          top: -4,
                          child: Container(
                            width: 18,
                            height: 18,
                            alignment: Alignment.center,
                            decoration: const BoxDecoration(
                              color: Color(0xFFE53935),
                              shape: BoxShape.circle,
                            ),
                            child: const Text(
                              '3',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // ===== البحث: النص يمين والأيقونة شمال =====
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: TextField(
                  decoration: InputDecoration(
                    hintText: 'اكتب وجهتك',
                    suffixIcon: const Icon(
                      Icons.search,
                      color: AppColors.primary,
                      size: 27,
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(
                      vertical: 14,
                      horizontal: 20,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(28),
                      borderSide: const BorderSide(color: Color(0xFFE7E2DE)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(28),
                      borderSide: const BorderSide(color: Color(0xFFE7E2DE)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(28),
                      borderSide: const BorderSide(color: AppColors.primary),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // ===== الشيبس: لازقة يمين =====
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Row(
                  children: const [
                    _QuickChip(
                      icon: Icons.star_border_rounded,
                      label: 'أماكن محفوظة',
                    ),
                    SizedBox(width: 10),
                    _QuickChip(icon: Icons.history_rounded, label: 'أخيرة'),
                  ],
                ),
              ),
              const SizedBox(height: 10),

              // ===== الخريطة + العناصر اللي فوقها =====
              SizedBox(
                height: 230,
                child: Stack(
                  children: [
                    const Positioned.fill(child: BusMapView()),
                    // احذف الـ Positioned دول لو BusMapView عندها نفس العناصر
                    Positioned(
                      top: 22,
                      left: 22,
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.directions_bus_rounded,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                    ),
                    if (false)
                      Positioned(
                        bottom: 18,
                        left: 14,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(22),
                            boxShadow: const [
                              BoxShadow(color: Colors.black12, blurRadius: 4),
                            ],
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'تحديد موقعي',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              SizedBox(width: 6),
                              Icon(
                                Icons.my_location,
                                size: 18,
                                color: AppColors.primary,
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              // ===== عنوان القائمة: النص يمين والفلتر شمال =====
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 14, 22, 8),
                child: Row(
                  children: const [
                    Text(
                      'الأتوبيسات المتاحة',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Spacer(),
                    Icon(Icons.tune, color: Colors.black54, size: 22),
                  ],
                ),
              ),

              Expanded(
                child: AnimatedBuilder(
                  animation: controller,
                  builder: (_, _) => controller.isLoading
                      ? const Center(
                          child: CircularProgressIndicator(
                            color: AppColors.primary,
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
                          itemCount: controller.buses.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 12),
                          itemBuilder: (_, i) =>
                              _BusTile(bus: controller.buses[i]),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickChip extends StatelessWidget {
  const _QuickChip({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: const Color(0xFFF0EAE5)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // RTL: الأيقونة يمين النص
        Icon(icon, size: 18, color: AppColors.primary),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
        ),
      ],
    ),
  );
}

class _BusTile extends StatelessWidget {
  const _BusTile({required this.bus});
  final Bus bus;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(22),
    elevation: 1.5,
    shadowColor: Colors.black12,
    child: InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => BusDetailsPage(bus: bus)),
      ),
      child: SizedBox(
        height: 88,
        child: Row(
          children: [
            // الصورة: أقصى اليمين
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: ClipOval(
                child: Image.asset(
                  'assets/bus.png',
                  width: 56,
                  height: 56,
                  fit: BoxFit.cover,
                ),
              ),
            ),
            // النص: محاذي يمين
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'خط ${bus.line}',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const Icon(
                        Icons.chevron_left,
                        size: 20,
                        color: Colors.black87,
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'اتجاه: ${bus.route}',
                    style: const TextStyle(color: Colors.black54, fontSize: 12),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'مقاعد متاحة ${bus.seats}',
                        style: const TextStyle(
                          color: Colors.black45,
                          fontSize: 11,
                        ),
                      ),
                      const SizedBox(width: 3),
                      const Icon(
                        Icons.person_outline,
                        size: 14,
                        color: Colors.black38,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // الوقت والمسافة: أقصى الشمال (LTR)
            Directionality(
              textDirection: TextDirection.ltr,
              child: Padding(
                padding: const EdgeInsets.only(left: 16, right: 6),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.access_time_rounded,
                          color: AppColors.primary,
                          size: 14,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          bus.eta,
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: Text(
                        bus.distance,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
