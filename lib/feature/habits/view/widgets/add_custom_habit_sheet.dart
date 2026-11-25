import 'package:flutter/material.dart';
import 'package:great_quran/core/helpers/extensions.dart';
import 'package:great_quran/core/theme/dimensions.dart';
import 'package:great_quran/feature/habits/logic/models/habit_item.dart';
import 'package:great_quran/feature/habits/logic/providers/habits_provider.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

class AddCustomHabitSheet extends ConsumerStatefulWidget {
  const AddCustomHabitSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const AddCustomHabitSheet(),
    );
  }

  @override
  ConsumerState<AddCustomHabitSheet> createState() =>
      _AddCustomHabitSheetState();
}

class _AddCustomHabitSheetState extends ConsumerState<AddCustomHabitSheet> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    final title = _titleController.text.trim();
    final description = _descriptionController.text.trim();
    final id = 'custom_${DateTime.now().millisecondsSinceEpoch}';

    final habit = HabitItem(
      id: id,
      title: title,
      description: description,
      category: HabitCategory.custom,
      isCustom: true,
    );

    await ref.read(DailyHabitsNotifier.provider.notifier).addCustomHabit(habit);

    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final primary = context.colorScheme.primary;
    final bottomPadding = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      decoration: BoxDecoration(
        color: context.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(
        D.sizeLarge,
        D.sizeLarge,
        D.sizeLarge,
        D.sizeLarge + bottomPadding,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: D.sizeMedium),
            Text(
              "إضافة عبادة جديدة",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: primary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              "ستُضاف إلى قائمة عباداتك اليومية على جهازك",
              style: TextStyle(
                fontSize: 12,
                color: context.colorScheme.onSurface.withValues(alpha: 0.55),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: D.sizeLarge),
            TextFormField(
              controller: _titleController,
              textDirection: TextDirection.rtl,
              decoration: InputDecoration(
                labelText: "اسم العبادة *",
                hintText: "مثال: صدقة يومية، قراءة حديث...",
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(D.sizeMedium),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(D.sizeMedium),
                  borderSide: BorderSide(color: primary, width: 1.5),
                ),
              ),
              validator: (val) {
                if (val == null || val.trim().isEmpty) {
                  return "يرجى كتابة اسم العبادة";
                }
                if (val.trim().length > 60) {
                  return "الاسم طويل جداً (60 حرف كحد أقصى)";
                }
                return null;
              },
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: D.sizeMedium),
            TextFormField(
              controller: _descriptionController,
              textDirection: TextDirection.rtl,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: "وصف مختصر (اختياري)",
                hintText: "مثال: تذكير بالنية أو الفضل...",
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(D.sizeMedium),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(D.sizeMedium),
                  borderSide: BorderSide(color: primary, width: 1.5),
                ),
              ),
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: D.sizeLarge),
            ElevatedButton(
              onPressed: _isLoading ? null : _submit,
              style: ElevatedButton.styleFrom(
                backgroundColor: primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(D.sizeMedium),
                ),
                elevation: 0,
              ),
              child: _isLoading
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : const Text(
                      "إضافة العبادة",
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
