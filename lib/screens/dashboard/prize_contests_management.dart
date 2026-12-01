part of 'partner_dashboard.dart';

String _prizeContestStatus(Map<String, dynamic> item) {
  final end = DateTime.tryParse(item['ends_at']?.toString() ?? '');
  final start = DateTime.tryParse(item['starts_at']?.toString() ?? '');
  final now = DateTime.now();
  if (item['status'] == 'closed') return 'مغلقة';
  if (end != null && !end.isAfter(now)) return 'منتهية';
  switch (item['status']) {
    case 'draft': return 'مسودة — بانتظار تفعيل الإدارة';
    case 'paused': return 'متوقفة';
    case 'active': return start != null && start.isAfter(now) ? 'مجدولة' : 'نشطة';
    default: return 'حالة غير معروفة';
  }
}

/// Independent contest screen. Does not modify existing orders/offers/ringing.
class _PrizeContestsManagementPage extends StatefulWidget {
  const _PrizeContestsManagementPage();

  @override
  State<_PrizeContestsManagementPage> createState() => _PrizeContestsManagementPageState();
}

class _PrizeContestsManagementPageState extends State<_PrizeContestsManagementPage> {
  bool _loading = false;
  String? _error;
  List<Map<String, dynamic>> _contests = const [];

  @override
  void initState() { super.initState(); _refresh(); }

  Future<void> _refresh() async {
    setState(() { _loading = true; _error = null; });
    try {
      final rows = await PrizeManagementRepository.instance.listContests();
      if (mounted) setState(() => _contests = rows);
    } catch (_) {
      if (mounted) setState(() => _error = 'تعذر تحميل المسابقات. تأكد من تفعيل خدمة الجوائز وصلاحيات المتجر.');
    } finally { if (mounted) setState(() => _loading = false); }
  }

  Future<void> _createContest() async {
    final title = TextEditingController();
    final description = TextEditingController();
    DateTime start = DateTime.now();
    DateTime end = start.add(const Duration(days: 7));
    PlatformFile? photo;
    bool showWhenExhausted = true;
    final groups = <Map<String, dynamic>>[];
    final formKey = GlobalKey<FormState>();
    try {
      final submitted = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(builder: (context, update) => AlertDialog(
          title: const Text('مسابقة جديدة'),
          content: SizedBox(width: 420, child: Form(key: formKey, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
            if (photo?.bytes != null) Image.memory(photo!.bytes!, height: 150, width: double.infinity, fit: BoxFit.cover),
            OutlinedButton.icon(onPressed: () async {
              try {
                final picked = await pickPartnerPhotoFromGallery();
                if (!context.mounted || picked == null) return;
                if (picked.size > 5 * 1024 * 1024) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('حجم الصورة يجب ألا يتجاوز 5 MB')));
                  return;
                }
                update(() => photo = picked);
              } catch (_) {
                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر اختيار الصورة')));
              }
            }, icon: const Icon(Icons.photo_library_outlined), label: Text(photo == null ? 'إضافة صورة المسابقة' : 'تغيير الصورة')),
            const Text('الصورة مطلوبة وتظهر للعميل ضمن بطاقة المسابقة. تُنشر بعد تفعيل الإدارة.'),
            TextFormField(controller: title, maxLength: 100, decoration: const InputDecoration(labelText: 'عنوان المسابقة'), validator: (v) => (v ?? '').trim().isEmpty ? 'اكتب العنوان' : null),
            TextFormField(controller: description, maxLines: 3, decoration: const InputDecoration(labelText: 'وصف المسابقة')),
            ListTile(title: const Text('تاريخ البداية'), subtitle: Text('${start.year}-${start.month}-${start.day}'), onTap: () async {
              final picked = await showDatePicker(context: context, initialDate: start, firstDate: DateTime.now().subtract(const Duration(days: 1)), lastDate: DateTime.now().add(const Duration(days: 730)));
              if (context.mounted && picked != null) update(() => start = picked);
            }),
            ListTile(title: const Text('تاريخ النهاية'), subtitle: Text('${end.year}-${end.month}-${end.day}'), onTap: () async {
              final picked = await showDatePicker(context: context, initialDate: end.isBefore(start) ? start : end, firstDate: start, lastDate: start.add(const Duration(days: 730)));
              if (context.mounted && picked != null) update(() => end = DateTime(picked.year, picked.month, picked.day, 23, 59, 59));
            }),
            const Divider(),
            Text('الجوائز والرموز (${groups.fold<int>(0, (sum, g) => sum + (g['count'] as int))})'),
            for (final group in groups) ListTile(title: Text(group['title'].toString()),
              subtitle: Text('عدد الرموز: ${group['count']}'),
              trailing: IconButton(icon: const Icon(Icons.delete_outline), onPressed: () => update(() => groups.remove(group)))),
            OutlinedButton.icon(onPressed: groups.length >= 20 ? null : () async {
              final group = await _configurePrizeGroup(context);
              if (context.mounted && group != null) update(() => groups.add(group));
            }, icon: const Icon(Icons.add), label: const Text('إضافة جائزة ورموزها')),
            SwitchListTile(title: const Text('إبقاء المسابقة ظاهرة بعد نفاد الرموز'), value: showWhenExhausted, onChanged: (value) => update(() => showWhenExhausted = value)),
          ])))),
          actions: [TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('إلغاء')),
            FilledButton(onPressed: photo?.bytes == null || groups.isEmpty || groups.fold<int>(0, (sum, g) => sum + (g['count'] as int)) > 1000 ? null : () { if (formKey.currentState!.validate()) Navigator.pop(dialogContext, true); }, child: const Text('إنشاء المسابقة وتوليد الرموز'))],
        )),
      );
      if (submitted != true || !mounted) return;
      if (!end.isAfter(start)) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تاريخ النهاية يجب أن يكون بعد البداية'))); return; }
      setState(() => _loading = true);
      try {
        final repo = PrizeManagementRepository.instance;
        final path = await repo.uploadContestImage(photo!.bytes!, photo!.extension ?? 'jpg');
        await repo.createCompleteContest(imagePath: path, title: title.text, description: description.text, startsAt: start, endsAt: end, showWhenExhausted: showWhenExhausted, groups: groups);
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم إنشاء المسابقة والجوائز والرموز — بانتظار تفعيل الإدارة')));
        await _refresh();
      } catch (_) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر إنشاء المسابقة. راجع الصلاحيات وخدمة الجوائز.')));
      } finally { if (mounted) setState(() => _loading = false); }
    } finally { title.dispose(); description.dispose(); }
  }

  Future<Map<String, dynamic>?> _configurePrizeGroup(BuildContext parent) async {
    final repo = PrizeManagementRepository.instance;
    List<Map<String, dynamic>> products;
    try { products = await repo.listStoreProducts(); } catch (_) {
      if (parent.mounted) ScaffoldMessenger.of(parent).showSnackBar(const SnackBar(content: Text('تعذر تحميل المنتجات')));
      return null;
    }
    if (!parent.mounted) return null;
    final title = TextEditingController();
    final count = TextEditingController(text: '20');
    final amount = TextEditingController();
    final qty = TextEditingController(text: '1');
    final items = <Map<String, dynamic>>[];
    String type = 'free_products';
    String? product, variant;
    List<Map<String, dynamic>> variants = [];
    bool loading = false;
    final key = GlobalKey<FormState>();
    try {
      return await showDialog<Map<String, dynamic>>(context: parent, builder: (ctx) => StatefulBuilder(builder: (ctx, update) => AlertDialog(
        title: const Text('تحديد الجائزة والرموز'),
        content: SizedBox(width: 420, child: Form(key: key, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextFormField(controller: title, decoration: const InputDecoration(labelText: 'اسم الجائزة'), validator: (v) => (v ?? '').trim().isEmpty ? 'مطلوب' : null),
          DropdownButtonFormField<String>(initialValue: type, items: const [
            DropdownMenuItem(value: 'free_products', child: Text('منتجات مجانية')),
            DropdownMenuItem(value: 'fixed_discount', child: Text('خصم بالدينار')),
            DropdownMenuItem(value: 'percent_discount', child: Text('خصم بالنسبة')),
          ], onChanged: (v) => update(() => type = v!)),
          if (type != 'free_products') TextFormField(controller: amount, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'قيمة الخصم'), validator: (v) {
            final n = num.tryParse(v ?? ''); return n == null || !n.isFinite || n <= 0 || (type == 'percent_discount' && n > 100) ? 'قيمة غير صحيحة' : null;
          }),
          if (type == 'free_products') ...[
            DropdownButtonFormField<String>(isExpanded: true, initialValue: product, decoration: const InputDecoration(labelText: 'المنتج'), items: products.map((p) => DropdownMenuItem(value: p['id'].toString(), child: Text(p['name'].toString(), overflow: TextOverflow.ellipsis))).toList(), onChanged: loading ? null : (id) async {
              update(() { product = id; variant = null; variants = []; loading = true; });
              try { final rows = await repo.listStoreProductVariants(id!); if (ctx.mounted) update(() { variants = rows; loading = false; }); }
              catch (_) { if (ctx.mounted) update(() { product = null; loading = false; }); }
            }),
            if (loading) const LinearProgressIndicator(),
            if (!loading && variants.isNotEmpty) DropdownButtonFormField<String>(key: ValueKey(product), isExpanded: true, initialValue: variant, decoration: const InputDecoration(labelText: 'الحجم'), items: variants.map((v) => DropdownMenuItem(value: v['id'].toString(), child: Text((v['name'] ?? v['title'] ?? 'حجم').toString()))).toList(), onChanged: (v) => update(() => variant = v)),
            TextField(controller: qty, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'الكمية')),
            OutlinedButton(onPressed: loading || product == null || (variants.isNotEmpty && variant == null) || items.length >= 30 ? null : () {
              final q = int.tryParse(qty.text); if (q == null || q < 1 || q > 9999) return;
              if (items.any((i) => i['product_id'] == product && i['variant_id'] == variant)) return;
              update(() => items.add({'product_id': product, 'variant_id': variant, 'quantity': q}));
            }, child: const Text('إضافة المنتج للجائزة')),
            for (final item in items) ListTile(title: Text(products.firstWhere((p) => p['id'].toString() == item['product_id'])['name'].toString()), subtitle: Text('الكمية: ${item['quantity']}'), trailing: IconButton(icon: const Icon(Icons.delete_outline), onPressed: () => update(() => items.remove(item)))),
          ],
          TextFormField(controller: count, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'عدد الرموز'), validator: (v) { final n = int.tryParse(v ?? ''); return n == null || n < 1 || n > 1000 ? 'من 1 إلى 1000' : null; }),
        ])))),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          FilledButton(onPressed: loading || (type == 'free_products' && items.isEmpty) ? null : () {
            if (!key.currentState!.validate()) return;
            Navigator.pop(ctx, <String, dynamic>{'title': title.text.trim(), 'prize_type': type, 'count': int.parse(count.text), 'min_paid_subtotal': 0, if (type == 'free_products') 'products': items, if (type != 'free_products') 'discount_value': num.parse(amount.text)});
          }, child: const Text('حفظ الجائزة'))],
      )));
    } finally { title.dispose(); count.dispose(); amount.dispose(); qty.dispose(); }
  }

  Future<void> _archiveContest(Map<String, dynamic> item) async {
    if (_loading) return;
    final confirmed = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('حذف المسابقة؟'),
      content: Text('سيتم حذف مسابقة ${item['title'] ?? ''} نهائياً إذا لم يفز بها أي عميل. المسابقات المرتبطة بفائزين محمية.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حذف المسابقة')),
      ],
    ));
    if (!mounted || confirmed != true || _loading) return;
    setState(() => _loading = true);
    try {
      await PrizeManagementRepository.instance.archiveContest(item['id'].toString());
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم حذف المسابقة نهائياً')));
      await _refresh();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString().contains('PRIZE_DELETE_HAS_CLAIMS') ? 'لا يمكن حذف مسابقة مرتبطة بفائزين' : 'تعذر حذف المسابقة. تحقق من الصلاحيات وتحديث خدمة الجوائز.')));
    } finally { if (mounted) setState(() => _loading = false); }
  }

  Future<void> _editContest(Map<String, dynamic> item, String action) async {
    if (_loading) return;
    final repo = PrizeManagementRepository.instance;
    final id = item['id'].toString();
    setState(() => _loading = true);
    try {
      if (action == 'image') {
        final photo = await pickPartnerPhotoFromGallery();
        if (!mounted || photo?.bytes == null) return;
        final path = await repo.uploadContestImage(photo!.bytes!, photo.extension ?? 'jpg');
        await repo.updateContestImage(id, path);
      } else {
        final oldEnd = DateTime.parse(item['ends_at'].toString()).toLocal();
        final now = DateTime.now();
        final base = oldEnd.isAfter(now) ? oldEnd : now;
        final first = DateTime(base.year, base.month, base.day).add(const Duration(days: 1));
        final picked = await showDatePicker(context: context, initialDate: first,
          firstDate: first, lastDate: first.add(const Duration(days: 730)));
        if (!mounted || picked == null) return;
        await repo.extendContest(id, DateTime(picked.year, picked.month, picked.day, 23, 59, 59));
      }
      await _refresh();
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر حفظ تعديل المسابقة. تحقق من الصورة والصلاحيات.')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('المسابقات والجوائز'), actions: [IconButton(tooltip: 'تقارير الجوائز', onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const _PrizeMerchantReportPage())), icon: const Icon(Icons.bar_chart)), IconButton(onPressed: _loading ? null : _refresh, icon: const Icon(Icons.refresh))]),
    floatingActionButton: FloatingActionButton.extended(onPressed: _loading ? null : _createContest, icon: const Icon(Icons.add), label: const Text('مسابقة جديدة')),
    body: _loading ? const Center(child: CircularProgressIndicator()) : _error != null
      ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(_error!, textAlign: TextAlign.center)))
      : _contests.isEmpty ? const Center(child: Text('لا توجد مسابقات لهذا المتجر بعد'))
      : ListView.builder(padding: const EdgeInsets.fromLTRB(12, 12, 12, 96), itemCount: _contests.length, itemBuilder: (context, index) {
          final item = _contests[index];
          final imageUrl = PrizeManagementRepository.instance.contestImageUrl(item);
          return Card(key: ValueKey(item['id']), child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (imageUrl.isNotEmpty)
                ClipRRect(borderRadius: BorderRadius.circular(12), child: PersistentNetworkImage(
                  url: imageUrl, height: 135, fit: BoxFit.cover, cacheWidth: 1200,
                  errorBuilder: (_, _, _) => const Center(child: Text('تعذر عرض الصورة')))),
              Text(item['title']?.toString() ?? 'مسابقة', style: Theme.of(context).textTheme.titleMedium),
              Text(_prizeContestStatus(item)),
              Text(item['description']?.toString() ?? ''),
              Wrap(spacing: 8, runSpacing: 4, children: [
                if (item['status'] != 'closed') OutlinedButton.icon(onPressed: () => _editContest(item, 'image'),
                  icon: const Icon(Icons.photo_library_outlined), label: Text(imageUrl.isEmpty ? 'إضافة صورة' : 'تغيير الصورة')),
                if (item['status'] != 'closed') OutlinedButton(onPressed: () => _editContest(item, 'extend'), child: const Text('تمديد المسابقة')),
                OutlinedButton.icon(onPressed: () => _archiveContest(item), icon: const Icon(Icons.delete_outline), label: const Text('حذف المسابقة')),
                OutlinedButton.icon(onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => _PrizeStatsPage(contestId: item['id'].toString()))), icon: const Icon(Icons.bar_chart), label: const Text('الإحصائيات والفائزون')),
                FilledButton(onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => _PrizeGroupsPage(key: ValueKey(item['id']), contest: item))),
                  child: const Text('الجوائز والرموز')),
              ]),
            ]),
          ));
        }),
  );
}


/// Prize groups and code issuance are additive to the existing merchant UI.
class _PrizeGroupsPage extends StatefulWidget {
  final Map<String, dynamic> contest;
  const _PrizeGroupsPage({super.key, required this.contest});
  @override
  State<_PrizeGroupsPage> createState() => _PrizeGroupsPageState();
}

class _PrizeGroupsPageState extends State<_PrizeGroupsPage> {
  List<Map<String, dynamic>> groups = [];
  bool busy = false;
  String? error;
  String get contestId => widget.contest['id'].toString();
  @override
  void initState() { super.initState(); refresh(); }
  Future<void> refresh() async {
    setState(() { busy = true; error = null; });
    try {
      final result = await PrizeManagementRepository.instance.listGroups(contestId);
      if (mounted) setState(() => groups = result);
    } catch (_) { if (mounted) setState(() => error = 'تعذر جلب الجوائز. تحقق من صلاحيات قاعدة البيانات.'); }
    finally { if (mounted) setState(() => busy = false); }
  }
  void notice(String message) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }
  Future<void> addGroup() async {
    final title = TextEditingController();
    final amount = TextEditingController();
    final minimum = TextEditingController(text: '0');
    String type = 'fixed_discount';
    final key = GlobalKey<FormState>();
    try {
      final ok = await showDialog<bool>(context: context, builder: (ctx) => StatefulBuilder(
        builder: (ctx, update) => AlertDialog(title: const Text('إضافة جائزة'),
          content: SizedBox(width: 420, child: Form(key: key, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextFormField(controller: title, decoration: const InputDecoration(labelText: 'اسم الجائزة'), validator: (v) => (v ?? '').trim().isEmpty ? 'مطلوب' : null),
            DropdownButtonFormField<String>(initialValue: type, decoration: const InputDecoration(labelText: 'نوع الجائزة'), items: const [
              DropdownMenuItem(value: 'fixed_discount', child: Text('خصم بالدينار')),
              DropdownMenuItem(value: 'percent_discount', child: Text('خصم بالنسبة')),
              DropdownMenuItem(value: 'free_products', child: Text('منتجات مجانية')),
            ], onChanged: (v) => update(() => type = v!)),
            if (type != 'free_products') TextFormField(controller: amount, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'قيمة الخصم'), validator: (v) {
              final n = num.tryParse((v ?? '').trim());
              return n == null || !n.isFinite || n <= 0 || (type == 'percent_discount' && n > 100) ? 'قيمة غير صحيحة' : null;
            }),
            if (type != 'free_products') TextFormField(controller: minimum, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'الحد الأدنى للمنتجات المدفوعة'), validator: (v) {
              final n = num.tryParse((v ?? '').trim()); return n == null || !n.isFinite || n < 0 ? 'قيمة غير صحيحة' : null;
            }),
          ])))), actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
            FilledButton(onPressed: () { if (key.currentState!.validate()) Navigator.pop(ctx, true); }, child: const Text('حفظ'))])));
      if (ok != true || !mounted) return;
      setState(() => busy = true);
      try {
        await PrizeManagementRepository.instance.createPrizeGroup(contestId: contestId, title: title.text,
          prizeType: type, discountValue: type == 'free_products' ? null : num.parse(amount.text),
          minimumPaidSubtotal: type == 'free_products' ? 0 : num.parse(minimum.text));
        notice('تمت إضافة الجائزة'); await refresh();
      } catch (_) { notice('تعذر إنشاء الجائزة. تأكد أن المسابقة مسودة ولديك صلاحية.'); }
      finally { if (mounted) setState(() => busy = false); }
    } finally { title.dispose(); amount.dispose(); minimum.dispose(); }
  }
  Future<void> addProduct(Map<String, dynamic> group) async {
    final quantity = TextEditingController(text: '1');
    String? selectedProductId;
    String? selectedVariantId;
    List<Map<String, dynamic>> variants = [];
    bool loadingVariants = false;
    try {
      final products = await PrizeManagementRepository.instance.listStoreProducts();
      if (!mounted) return;
      if (products.isEmpty) { notice('ماكو منتجات مسجلة بهذا المتجر'); return; }
      final ok = await showDialog<bool>(context: context, builder: (ctx) => StatefulBuilder(
        builder: (ctx, update) => AlertDialog(
          title: const Text('اختيار منتج مجاني'),
          content: SizedBox(width: 420, child: SingleChildScrollView(child: Column(
            mainAxisSize: MainAxisSize.min, children: [
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: selectedProductId,
                decoration: const InputDecoration(labelText: 'منتج من متجرك'),
                items: products.map((p) => DropdownMenuItem<String>(
                  value: p['id'].toString(),
                  child: Text(p['name']?.toString() ?? 'منتج', overflow: TextOverflow.ellipsis),
                )).toList(),
                onChanged: (id) async {
                  update(() { selectedProductId = id; selectedVariantId = null;
                    variants = []; loadingVariants = id != null; });
                  if (id == null) return;
                  try {
                    final result = await PrizeManagementRepository.instance.listStoreProductVariants(id);
                    if (!ctx.mounted || selectedProductId != id) return;
                    update(() { variants = result; loadingVariants = false; });
                  } catch (_) {
                    if (!ctx.mounted || selectedProductId != id) return;
                    update(() { selectedProductId = null; loadingVariants = false; });
                    ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(
                      content: Text('تعذر تحميل أحجام المنتج، حاول مرة ثانية')));
                  }
                },
              ),
              if (loadingVariants) const LinearProgressIndicator(),
              if (!loadingVariants && variants.isNotEmpty)
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: selectedVariantId,
                  decoration: const InputDecoration(labelText: 'الحجم (اختياري)'),
                  items: [
                    const DropdownMenuItem<String>(value: null, child: Text('بدون حجم')),
                    ...variants.map((v) => DropdownMenuItem<String>(
                      value: v['id'].toString(),
                      child: Text((v['name'] ?? v['title'] ?? v['label'] ?? 'حجم').toString(),
                        overflow: TextOverflow.ellipsis),
                    )),
                  ],
                  onChanged: (id) => update(() => selectedVariantId = id),
                ),
              TextField(controller: quantity, keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'الكمية')),
            ],
          ))),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
            FilledButton(onPressed: selectedProductId == null || loadingVariants
                ? null : () => Navigator.pop(ctx, true), child: const Text('إضافة')),
          ],
        ),
      ));
      if (ok != true || !mounted) return;
      final q = int.tryParse(quantity.text.trim());
      if (selectedProductId == null ||
          !products.any((p) => p['id']?.toString() == selectedProductId) ||
          (selectedVariantId != null &&
            !variants.any((v) => v['id']?.toString() == selectedVariantId)) ||
          q == null || q < 1) {
        notice('اختار منتج وحجم صحيح وتأكد من الكمية'); return;
      }
      try {
        await PrizeManagementRepository.instance.addFreeProduct(
          groupId: group['id'].toString(), productId: selectedProductId!,
          variantId: selectedVariantId, quantity: q);
        notice('تمت إضافة المنتج المجاني');
        await refresh();
      } catch (_) { notice('تعذرت إضافة المنتج. تحقق من الصلاحيات وبيانات الحجم.'); }
    } catch (_) {
      notice('تعذر تحميل منتجات المتجر. تحقق من الاتصال والصلاحيات.');
    } finally { quantity.dispose(); }
  }
  Future<void> issue(Map<String, dynamic> group) async {
    final count = TextEditingController(text: '1');
    final uses = TextEditingController(text: '1');
    final label = TextEditingController();
    try {
      final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(title: const Text('توليد رموز الجوائز'),
        content: SizedBox(width: 420, child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: count, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'عدد الرموز')),
          TextField(controller: uses, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'أقصى استخدامات لكل رمز')),
          TextField(controller: label, decoration: const InputDecoration(labelText: 'اسم الدفعة (اختياري)')),
        ])), actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('توليد'))]));
      if (ok != true || !mounted) return;
      final n = int.tryParse(count.text.trim()); final u = int.tryParse(uses.text.trim());
      if (n == null || n < 1 || n > 1000 || u == null || u < 1 || u > 100000) { notice('عدد الرموز 1–1000، والاستخدامات 1–100000'); return; }
      setState(() => busy = true);
      try {
        final codes = await PrizeManagementRepository.instance.issueCodes(contestId: contestId,
          groupId: group['id'].toString(), count: n, maxRedemptions: u, label: label.text.trim());
        if (!mounted) return;
        await showDialog<void>(context: context, builder: (ctx) => AlertDialog(title: Text('تم توليد ${codes.length} رمز'),
          content: SizedBox(width: 350, height: 320, child: SelectableText(codes.map((c) => c['prize_code']?.toString() ?? '').join('\n'))),
          actions: [FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('إغلاق'))]));
      } catch (_) { notice('تعذر توليد الرموز. تأكد من جاهزية المسابقة وصلاحياتها.'); }
      finally { if (mounted) setState(() => busy = false); }
    } finally { count.dispose(); uses.dispose(); label.dispose(); }
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.contest['title']?.toString() ?? 'جوائز المسابقة'),
      actions: [IconButton(onPressed: busy ? null : refresh, icon: const Icon(Icons.refresh))]),
    floatingActionButton: FloatingActionButton.extended(onPressed: busy || widget.contest['status'] != 'draft' ? null : addGroup,
      icon: const Icon(Icons.add), label: const Text('جائزة جديدة')),
    body: busy ? const Center(child: CircularProgressIndicator()) : error != null
      ? Center(child: Text(error!)) : groups.isEmpty
      ? const Center(child: Text('لا توجد جوائز بعد'))
      : ListView.builder(padding: const EdgeInsets.fromLTRB(12, 12, 12, 96), itemCount: groups.length,
        itemBuilder: (ctx, index) { final group = groups[index]; final free = group['prize_type'] == 'free_products';
          return Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(group['title']?.toString() ?? 'جائزة', style: Theme.of(context).textTheme.titleMedium),
            Text(free ? 'منتجات مجانية' : '${group['prize_type'] == 'percent_discount' ? 'نسبة خصم' : 'خصم ثابت'}: ${group['discount_value']}'),
            if (!free) Text('الحد الأدنى: ${group['min_paid_subtotal']}'),
            Wrap(spacing: 8, children: [
              if (free && widget.contest['status'] == 'draft') OutlinedButton.icon(onPressed: () => addProduct(group), icon: const Icon(Icons.add_shopping_cart), label: const Text('إضافة منتج')),
              OutlinedButton.icon(onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => _PrizeCodeHistoryPage(contestId: contestId,
                  groupId: group['id'].toString(), title: group['title']?.toString() ?? 'جائزة'))),
                icon: const Icon(Icons.list_alt), label: const Text('سجل الرموز')),
              FilledButton.tonalIcon(onPressed: const ['draft', 'active'].contains(widget.contest['status']) ? () => issue(group) : null, icon: const Icon(Icons.confirmation_number_outlined), label: const Text('توليد رموز')),
            ]),
          ])));
        }),
  );
}


/// Read-only merchant report. Fail visibly if SQL is not installed; no fabricated zeros.
class _PrizeMerchantReportPage extends StatefulWidget {
  const _PrizeMerchantReportPage();
  @override
  State<_PrizeMerchantReportPage> createState() => _PrizeMerchantReportPageState();
}

class _PrizeMerchantReportPageState extends State<_PrizeMerchantReportPage> {
  late Future<List<Map<String, dynamic>>> _report;
  @override
  void initState() { super.initState(); _reload(); }
  void _reload() => _report = PrizeManagementRepository.instance.contestReport();
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('تقارير المسابقات'), actions: [IconButton(
      tooltip: 'تحديث', icon: const Icon(Icons.refresh), onPressed: () => setState(_reload))]),
    body: FutureBuilder<List<Map<String, dynamic>>>(future: _report, builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const Center(child: CircularProgressIndicator());
      }
      if (snapshot.hasError) {
        return const Center(child: Padding(padding: EdgeInsets.all(24),
          child: Text('تعذر جلب التقرير. تأكد من تنفيذ SQL الخاص بالتقارير وصلاحيات المتجر.', textAlign: TextAlign.center)));
      }
      final rows = snapshot.data ?? [];
      if (rows.isEmpty) return const Center(child: Text('لا توجد مسابقات لعرض تقاريرها'));
      return ListView.builder(itemCount: rows.length, padding: const EdgeInsets.all(12), itemBuilder: (context, index) {
        final row = rows[index];
        String v(String key) => row[key]?.toString() ?? '0';
        return Card(child: ListTile(
          title: Text(row['title']?.toString() ?? 'مسابقة'),
          subtitle: Text('الحالة: ${row['status'] ?? '-'}\n'
            'الرموز: ${v('codes_count')}  |  المطالبات: ${v('claims_count')}\n'
            'الجوائز المستخدمة: ${v('consumed_count')}  |  المسترجعة: ${v('released_count')}'),
          isThreeLine: true,
        ));
      });
    }),
  );
}

/// A separate paginated history for exactly one contest and prize group.
class _PrizeCodeHistoryPage extends StatefulWidget {
  final String contestId, groupId, title, filter;
  const _PrizeCodeHistoryPage({required this.contestId, required this.groupId, required this.title, this.filter = 'all'});
  @override
  State<_PrizeCodeHistoryPage> createState() => _PrizeCodeHistoryPageState();
}

class _PrizeCodeHistoryPageState extends State<_PrizeCodeHistoryPage> {
  final _search = TextEditingController();
  late Future<List<Map<String, dynamic>>> _rows;
  int _offset = 0;
  String _query = '';
  @override
  void initState() { super.initState(); _load(); }
  void _load() {
    _rows = PrizeManagementRepository.instance.listCodes(widget.contestId, widget.groupId,
      search: _query, offset: _offset, filter: widget.filter);
  }
  @override
  void dispose() { _search.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text('${widget.filter == 'available' ? 'الرموز المتاحة' : widget.filter == 'unavailable' ? 'الرموز غير المتاحة' : 'الرموز'} — ${widget.title}')),
    body: Column(children: [
      Padding(padding: const EdgeInsets.all(12), child: TextField(controller: _search,
        decoration: InputDecoration(labelText: 'بحث بالرمز', suffixIcon: IconButton(
          icon: const Icon(Icons.search), onPressed: () => setState(() { _query = _search.text.trim(); _offset = 0; _load(); }))),
        onSubmitted: (_) => setState(() { _query = _search.text.trim(); _offset = 0; _load(); }))),
      Expanded(child: FutureBuilder<List<Map<String, dynamic>>>(future: _rows, builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
        if (snapshot.hasError) return Center(child: TextButton(onPressed: () => setState(_load), child: const Text('تعذر تحميل الرموز — إعادة المحاولة')));
        final rows = snapshot.data ?? [];
        return Column(children: [
          Expanded(child: rows.isEmpty ? const Center(child: Text('لا توجد رموز في هذه الصفحة')) : ListView.builder(
            itemCount: rows.length, itemBuilder: (context, i) {
              final row = rows[i];
              final code = row['code']?.toString() ?? '';
              return ListTile(title: Text(code), subtitle: Text('محجوز: ${row['claims_count']} | مستخدم: ${row['consumed_count']} | متبقي: ${row['remaining_claims']}\n${row['is_disabled'] == true ? 'معطل' : 'غير معطل'}'),
                trailing: IconButton(tooltip: 'نسخ الرمز', icon: const Icon(Icons.copy), onPressed: code.isEmpty ? null : () async {
                  await Clipboard.setData(ClipboardData(text: code));
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم نسخ الرمز')));
                }));
            })),
          SafeArea(top: false, child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
            TextButton(onPressed: _offset == 0 ? null : () => setState(() { _offset -= 50; _load(); }), child: const Text('السابق')),
            Text('صفحة ${_offset ~/ 50 + 1}'),
            TextButton(onPressed: rows.length < 50 ? null : () => setState(() { _offset += 50; _load(); }), child: const Text('التالي')),
          ])),
        ]);
      })),
    ]),
  );
}

class _PrizeStatsPage extends StatefulWidget {
  final String contestId;
  const _PrizeStatsPage({required this.contestId});
  @override
  State<_PrizeStatsPage> createState() => _PrizeStatsPageState();
}
class _PrizeStatsPageState extends State<_PrizeStatsPage> {
  late Future<List<Map<String, dynamic>>> _data;
  void _reload() => _data = PrizeManagementRepository.instance.contestStats(widget.contestId);
  @override
  void initState() { super.initState(); _reload(); }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('إحصائيات الجوائز'), actions: [IconButton(onPressed: () => setState(_reload), icon: const Icon(Icons.refresh))]),
    body: FutureBuilder<List<Map<String, dynamic>>>(future: _data, builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
      if (snapshot.hasError) return Center(child: TextButton(onPressed: () => setState(_reload), child: const Text('تعذر التحميل — إعادة المحاولة')));
      final rows = snapshot.data ?? [];
      if (rows.isEmpty) return const Center(child: Text('لا توجد مجموعات جوائز'));
      return ListView(children: rows.map((r) {
        final group = r['group_id'].toString();
        final title = r['prize_title'].toString();
        void codes(String filter) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => _PrizeCodeHistoryPage(contestId: widget.contestId, groupId: group, title: title, filter: filter)));
        void winners(String state) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => _PrizeWinnersPage(contestId: widget.contestId, groupId: group, state: state)));
        return Card(child: Column(children: [
          ListTile(title: Text(title)),
          ListTile(title: Text('إجمالي الجوائز: ${r['total_capacity']}'), onTap: () => codes('all'), trailing: const Icon(Icons.chevron_right)),
          ListTile(title: Text('المتاحة حالياً: ${r['remaining']}'), onTap: () => codes('available'), trailing: const Icon(Icons.chevron_right)),
          ListTile(title: Text('المحفوظة: ${r['saved']}'), onTap: () => winners('saved'), trailing: const Icon(Icons.chevron_right)),
          ListTile(title: Text('المستخدمة: ${r['used']}'), onTap: () => winners('used'), trailing: const Icon(Icons.chevron_right)),
          ListTile(title: Text('غير المتاحة: ${r['unavailable']}'), onTap: () => codes('unavailable'), trailing: const Icon(Icons.chevron_right)),
          ListTile(title: const Text('جميع الفائزين'), onTap: () => winners('all'), trailing: const Icon(Icons.chevron_right)),
        ]));
      }).toList());
    }),
  );
}
class _PrizeWinnersPage extends StatefulWidget {
  final String contestId, groupId, state;
  const _PrizeWinnersPage({required this.contestId, required this.groupId, required this.state});
  @override
  State<_PrizeWinnersPage> createState() => _PrizeWinnersPageState();
}
class _PrizeWinnersPageState extends State<_PrizeWinnersPage> {
  int _offset = 0;
  late Future<List<Map<String, dynamic>>> _data;
  void _reload() => _data = PrizeManagementRepository.instance.winners(widget.contestId, widget.groupId, widget.state, _offset);
  @override
  void initState() { super.initState(); _reload(); }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('الفائزون'), actions: [IconButton(onPressed: () => setState(_reload), icon: const Icon(Icons.refresh))]),
    body: FutureBuilder<List<Map<String, dynamic>>>(future: _data, builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
      if (snapshot.hasError) return Center(child: TextButton(onPressed: () => setState(_reload), child: const Text('تعذر التحميل — إعادة المحاولة')));
      final rows = snapshot.data ?? [];
      return Column(children: [Expanded(child: rows.isEmpty ? const Center(child: Text('لا يوجد فائزون في هذه الصفحة')) : ListView.builder(itemCount: rows.length, itemBuilder: (context, i) {
        final r = rows[i];
        final status = r['claim_state'] == 'used' ? 'مستخدمة' : r['claim_state'] == 'expired' ? 'منتهية' : 'محفوظة';
        return ListTile(title: Text('${r['winner_name']} — ${r['prize_title']}'), subtitle: Text('${r['prize_code']} | $status\n${r['claimed_at']}'));
      })), SafeArea(top: false, child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
        TextButton(onPressed: _offset == 0 ? null : () => setState(() { _offset -= 50; _reload(); }), child: const Text('السابق')),
        TextButton(onPressed: rows.length < 50 ? null : () => setState(() { _offset += 50; _reload(); }), child: const Text('التالي')),
      ]))]);
    }),
  );
}
