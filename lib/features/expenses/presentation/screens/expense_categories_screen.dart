import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/expense_record.dart';
import '../providers/expenses_providers.dart';

class ExpenseCategoriesScreen extends ConsumerWidget {
  const ExpenseCategoriesScreen({super.key});

  Future<void> _showCategoryDialog(
    BuildContext context,
    WidgetRef ref, {
    ExpenseCategory? existing,
  }) async {
    final TextEditingController controller = TextEditingController(
      text: existing?.name ?? '',
    );
    final GlobalKey<FormState> formKey = GlobalKey<FormState>();

    final bool? save = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: Text(existing == null ? 'Add Category' : 'Rename Category'),
          content: Form(
            key: formKey,
            child: TextFormField(
              controller: controller,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Category Name'),
              validator: (String? v) => (v == null || v.trim().isEmpty)
                  ? 'Category name is required'
                  : null,
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  Navigator.of(dialogContext).pop(true);
                }
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    if (save == true) {
      await ref
          .read(expensesRepositoryProvider)
          .saveCategory(
            categoryId: existing?.id,
            name: controller.text,
            isActive: existing?.isActive ?? true,
          );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<List<ExpenseCategory>> categoriesAsync = ref.watch(
      expenseCategoriesProvider,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Expense Categories')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showCategoryDialog(context, ref),
        child: const Icon(Icons.add),
      ),
      body: categoriesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (Object err, _) => Center(child: Text(err.toString())),
        data: (List<ExpenseCategory> categories) {
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
            itemCount: categories.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (BuildContext context, int index) {
              final ExpenseCategory cat = categories[index];
              return Card(
                child: ListTile(
                  title: Text(cat.name),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      IconButton(
                        tooltip: 'Rename',
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () =>
                            _showCategoryDialog(context, ref, existing: cat),
                      ),
                      Switch(
                        value: cat.isActive,
                        onChanged: (bool active) {
                          ref
                              .read(expensesRepositoryProvider)
                              .saveCategory(
                                categoryId: cat.id,
                                name: cat.name,
                                isActive: active,
                              );
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
