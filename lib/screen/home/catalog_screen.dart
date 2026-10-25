import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../getx_controller/catalog_getx_controller.dart';
import '../../utils/app_colors.dart';
import '../../widget/medical_card.dart';
import '../../widget/states.dart';
import 'service_details_screen.dart';
import 'staff_details_screen.dart';

class CatalogScreen extends StatefulWidget {
  const CatalogScreen({super.key, required this.doctors, this.categoryId, this.categoryName});
  final bool doctors;
  final String? categoryId;
  final String? categoryName;
  @override State<CatalogScreen> createState() => _CatalogScreenState();
}
class _CatalogScreenState extends State<CatalogScreen> {
  final search = TextEditingController();
  @override void initState() {
    super.initState();
    if (!widget.doctors && widget.categoryId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => Get.find<CatalogGetxController>().fetchServices(categoryId: widget.categoryId));
    }
  }
  @override void dispose() { search.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) {
    final c = Get.find<CatalogGetxController>();
    return Scaffold(appBar: AppBar(title: Text(widget.doctors ? 'الأطباء والفريق الطبي' : (widget.categoryName ?? 'الخدمات'))),
      body: Obx(() {
        final loading = widget.doctors ? c.loadingDoctors.value : c.loadingServices.value;
        final items = widget.doctors ? c.doctors : c.services;
        if (loading && items.isEmpty) return const LoadingState(label: 'جاري تحميل البيانات من الخادم...');
        return Column(children: [
          if (!widget.doctors) Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 12), child: TextField(controller: search, textInputAction: TextInputAction.search,
            onSubmitted: (v) => c.fetchServices(query: v, categoryId: widget.categoryId),
            decoration: InputDecoration(hintText: 'ابحثي عن خدمة طبية...', prefixIcon: const Icon(Icons.search_rounded), suffixIcon: IconButton(icon: const Icon(Icons.tune_rounded), onPressed: () => c.fetchServices(query: search.text, categoryId: widget.categoryId))))),
          if (!widget.doctors && widget.categoryId != null) Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 10), child: Align(alignment: Alignment.centerRight, child: Text('التصنيف: ${widget.categoryName ?? ''}', style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)))),
          Expanded(child: items.isEmpty
            ? ((widget.doctors ? c.doctorsError.value : c.servicesError.value).isNotEmpty ? ErrorState(message: widget.doctors ? c.doctorsError.value : c.servicesError.value, onRetry: () => widget.doctors ? c.fetchDoctors() : c.fetchServices(query: search.text, categoryId: widget.categoryId)) : const _EmptyCatalog())
            : RefreshIndicator(onRefresh: () => widget.doctors ? c.fetchDoctors() : c.fetchServices(query: search.text, categoryId: widget.categoryId), child: ListView.separated(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), itemCount: items.length, separatorBuilder: (_, __) => const SizedBox(height: 9), itemBuilder: (_, i) => MedicalCard(item: items[i], doctor: widget.doctors, onTap: () {
              if (widget.doctors) { Get.to(() => StaffDetailsScreen(staff: items[i])); } else { Get.to(() => ServiceDetailsScreen(item: items[i])); }
            }))),
          ),
        ]);
      }));
  }
}
class _EmptyCatalog extends StatelessWidget {
  const _EmptyCatalog();
  @override Widget build(BuildContext context) => const Center(child: Padding(padding: EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.search_off_rounded, size: 48, color: AppColors.muted), SizedBox(height: 12), Text('لا توجد نتائج مطابقة', style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.ink)), SizedBox(height: 5), Text('جرّبي كلمة بحث أخرى أو أعيدي تحميل القائمة.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted))])));
}
