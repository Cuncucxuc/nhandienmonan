import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/navigation_viewmodel.dart';
import '../../viewmodels/pantry_viewmodel.dart';
import '../../viewmodels/scan_viewmodel.dart';

class PantryShoppingView extends StatelessWidget {
  const PantryShoppingView({super.key});

  Future<void> _showAddPantryDialog(BuildContext context) async {
    final nameCtrl = TextEditingController();
    final qtyCtrl = TextEditingController(text: '200g');
    var selectedCategory = AppConstants.ingredientCategories.first;
    var expiryDays = 4;

    try {
      await showDialog<void>(
        context: context,
        builder: (dialogCtx) => StatefulBuilder(
          builder: (ctx, setDialogState) => AlertDialog(
            title: const Text('Thêm vào Tủ lạnh ảo'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Tên nguyên liệu *',
                      hintText: 'VD: Thịt bò, Cải ngọt...',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: qtyCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Số lượng hiện có',
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: selectedCategory,
                    decoration: const InputDecoration(labelText: 'Phân loại'),
                    items: AppConstants.ingredientCategories
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setDialogState(() => selectedCategory = v);
                    },
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Hạn dùng dự kiến:'),
                      Text(
                        '$expiryDays ngày',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                  Slider(
                    value: expiryDays.toDouble(),
                    min: 1,
                    max: 14,
                    divisions: 13,
                    label: '$expiryDays ngày',
                    onChanged: (v) =>
                        setDialogState(() => expiryDays = v.round()),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Hủy'),
              ),
              FilledButton(
                onPressed: () {
                  if (nameCtrl.text.trim().isEmpty) return;
                  final uid =
                      context.read<AuthViewModel>().currentUser?.uid ?? 'guest';
                  context.read<PantryViewModel>().addPantryItem(
                    uid: uid,
                    name: nameCtrl.text,
                    quantity: qtyCtrl.text,
                    category: selectedCategory,
                    expiryDaysLeft: expiryDays,
                    isManualUrgent: expiryDays <= 2,
                  );
                  Navigator.pop(ctx);
                },
                child: const Text('Thêm'),
              ),
            ],
          ),
        ),
      );
    } finally {
      nameCtrl.dispose();
      qtyCtrl.dispose();
    }
  }

  Future<void> _showAddShoppingDialog(BuildContext context) async {
    final nameCtrl = TextEditingController();
    final amountCtrl = TextEditingController(text: '1 phần');

    try {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Thêm mục cần mua'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Nguyên liệu cần mua *',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: amountCtrl,
                decoration: const InputDecoration(labelText: 'Định lượng'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () {
                if (nameCtrl.text.trim().isEmpty) return;
                final uid =
                    context.read<AuthViewModel>().currentUser?.uid ?? 'guest';
                context.read<PantryViewModel>().addShoppingItem(
                  uid: uid,
                  name: nameCtrl.text,
                  amount: amountCtrl.text,
                );
                Navigator.pop(ctx);
              },
              child: const Text('Lưu'),
            ),
          ],
        ),
      );
    } finally {
      nameCtrl.dispose();
      amountCtrl.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final pantryVM = context.watch<PantryViewModel>();
    final uid = context.watch<AuthViewModel>().currentUser?.uid ?? 'guest';

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Tủ lạnh & Giỏ đi chợ'),
          bottom: TabBar(
            labelColor: AppTheme.primaryGreen,
            indicatorColor: AppTheme.primaryGreen,
            tabs: [
              Tab(text: '🧊 Tủ lạnh (${pantryVM.pantryItems.length})'),
              Tab(text: '🛒 Cần mua (${pantryVM.pendingShoppingCount})'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: pantryVM.pantryItems.isEmpty
                              ? null
                              : () {
                                  context
                                      .read<ScanViewModel>()
                                      .loadFromPantryItems(
                                        pantryVM.pantryItems,
                                      );
                                  context.read<NavigationViewModel>().setTab(1);
                                },
                          icon: const Icon(
                            Icons.auto_awesome_rounded,
                            size: 18,
                          ),
                          label: const Text('Gợi ý món từ Tủ lạnh'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      OutlinedButton.icon(
                        onPressed: () => _showAddPantryDialog(context),
                        icon: const Icon(Icons.add_rounded),
                        label: const Text('Thêm'),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: pantryVM.pantryItems.isEmpty
                      ? const Center(
                          child: Text(
                            'Tủ lạnh đang trống. Hãy thêm nguyên liệu sẵn có ở nhà!',
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: pantryVM.pantryItems.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (_, idx) {
                            final item = pantryVM.pantryItems[idx];
                            return Card(
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: item.isUrgent
                                      ? Colors.amber.shade100
                                      : AppTheme.primaryGreen.withValues(
                                          alpha: 0.12,
                                        ),
                                  child: Icon(
                                    item.isUrgent
                                        ? Icons.priority_high_rounded
                                        : Icons.kitchen_rounded,
                                    color: item.isUrgent
                                        ? AppTheme.urgentAmber
                                        : AppTheme.primaryGreen,
                                  ),
                                ),
                                title: Text(
                                  '${item.name} • ${item.quantity}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                subtitle: Text(
                                  '${item.category} • ${item.isUrgent ? "⚠️ Sắp hết hạn (còn ${item.expiryDaysLeft} ngày)" : "Còn ${item.expiryDaysLeft} ngày"}',
                                  style: TextStyle(
                                    color: item.isUrgent
                                        ? AppTheme.urgentAmber
                                        : Colors.grey.shade700,
                                    fontSize: 12.5,
                                  ),
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      tooltip: 'Đánh dấu cần dùng gấp',
                                      onPressed: () =>
                                          pantryVM.toggleUrgent(uid, item.id),
                                      icon: Icon(
                                        item.isUrgent
                                            ? Icons
                                                  .local_fire_department_rounded
                                            : Icons
                                                  .local_fire_department_outlined,
                                        color: item.isUrgent
                                            ? AppTheme.urgentAmber
                                            : Colors.grey,
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Xóa',
                                      onPressed: () => pantryVM
                                          .deletePantryItem(uid, item.id),
                                      icon: const Icon(
                                        Icons.delete_outline_rounded,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
            Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _showAddShoppingDialog(context),
                          icon: const Icon(Icons.add_shopping_cart_rounded),
                          label: const Text('Thêm nguyên liệu cần mua'),
                        ),
                      ),
                      if (pantryVM.shoppingItems.any((e) => e.isChecked)) ...[
                        const SizedBox(width: 10),
                        TextButton(
                          onPressed: () =>
                              pantryVM.clearCheckedShoppingItems(uid),
                          child: const Text('Xóa mục đã mua'),
                        ),
                      ],
                    ],
                  ),
                ),
                Expanded(
                  child: pantryVM.shoppingItems.isEmpty
                      ? const Center(
                          child: Padding(
                            padding: EdgeInsets.all(24),
                            child: Text(
                              'Giỏ đi chợ đang trống.\nBạn có thể bấm "Mua thêm" ngay trong bất kỳ công thức nào còn thiếu nguyên liệu!',
                              textAlign: TextAlign.center,
                            ),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: pantryVM.shoppingItems.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (_, idx) {
                            final s = pantryVM.shoppingItems[idx];
                            return Card(
                              child: CheckboxListTile(
                                value: s.isChecked,
                                activeColor: AppTheme.primaryGreen,
                                onChanged: (_) =>
                                    pantryVM.toggleShoppingChecked(uid, s.id),
                                title: Text(
                                  '${s.name} (${s.amount})',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    decoration: s.isChecked
                                        ? TextDecoration.lineThrough
                                        : null,
                                  ),
                                ),
                                subtitle: s.fromRecipeTitle.isNotEmpty
                                    ? Text(
                                        'Cho món: ${s.fromRecipeTitle}',
                                        style: const TextStyle(fontSize: 12),
                                      )
                                    : null,
                                secondary: IconButton(
                                  onPressed: () =>
                                      pantryVM.deleteShoppingItem(uid, s.id),
                                  icon: const Icon(Icons.close_rounded),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
