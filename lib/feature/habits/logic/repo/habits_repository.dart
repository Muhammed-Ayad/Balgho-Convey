import 'dart:convert';
import 'package:great_quran/feature/habits/logic/models/habit_item.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract class IHabitsRepository {
  Future<DailyHabitsState> getDailyHabits();
  Future<void> toggleHabit(String habitId);
  Future<void> addCustomHabit(HabitItem habit);
  Future<void> deleteCustomHabit(String habitId);
}

class HabitsRepository implements IHabitsRepository {
  static final provider = Provider<IHabitsRepository>((ref) {
    return HabitsRepository();
  });

  static const String _prefKeyHabitsPrefix = 'habits_day_';
  static const String _prefKeyStreak = 'habits_streak_count';
  static const String _prefKeyLastCompletedDate = 'habits_last_completed_date';
  static const String _prefKeyCustomHabits = 'habits_custom_list';

  static final List<HabitItem> _defaultHabits = [
    const HabitItem(
      id: 'sunnah_fajr',
      title: "سنة الفجر",
      description: "ركعتان قبل صلاة الصبح (خير من الدنيا وما فيها)",
      category: HabitCategory.sunan,
    ),
    const HabitItem(
      id: 'sunnah_dhuhr',
      title: "راتبة الظهر",
      description: "أربع ركعات قبل الظهر وركعتان بعدها",
      category: HabitCategory.sunan,
    ),
    const HabitItem(
      id: 'sunnah_maghrib',
      title: "راتبة المغرب",
      description: "ركعتان بعد صلاة المغرب",
      category: HabitCategory.sunan,
    ),
    const HabitItem(
      id: 'sunnah_isha',
      title: "راتبة العشاء",
      description: "ركعتان بعد صلاة العشاء",
      category: HabitCategory.sunan,
    ),
    const HabitItem(
      id: 'sunnah_witr',
      title: "صلاة الوتر",
      description: "ختام صلاة الليل (أوتروا يا أهل القرآن)",
      category: HabitCategory.sunan,
    ),
    const HabitItem(
      id: 'sunnah_duha',
      title: "صلاة الضحى",
      description: "صلاة الأوابين (ركعتان تجزئ عن صدقة مفاصل الجسد)",
      category: HabitCategory.sunan,
    ),
    const HabitItem(
      id: 'azkar_sabah',
      title: "أذكار الصباح",
      description:
          "من قال: «بسم الله الذي لا يضر مع اسمه شيء...» ثلاثاً لم يضره شيء [أبو داود والترمذي]",
      category: HabitCategory.azkar,
    ),
    const HabitItem(
      id: 'azkar_masaa',
      title: "أذكار المساء",
      description: "سكينة وحفظ لليلتك امتثالاً للتوجيه النبوي الشريف",
      category: HabitCategory.azkar,
    ),
    const HabitItem(
      id: 'azkar_istighfar',
      title: "الاستغفار (100 مرة)",
      description:
          "اقتداءً بفعله ﷺ [صحيح مسلم: 2702]، وتطبيقاً لوعد الله: ﴿اسْتَغْفِرُوا رَبَّكُمْ إِنَّهُ كَانَ غَفَّارًا * يُرْسِلِ السَّمَاءَ عَلَيْكُم مِّدْرَارًا﴾ [نوح: 10-11]",
      category: HabitCategory.azkar,
    ),
    const HabitItem(
      id: 'azkar_salat_nabi',
      title: "الصلاة على النبي (100 مرة)",
      description: "يُكفى همك ويُغفر ذنبك وتُصلي عليك الملائكة",
      category: HabitCategory.azkar,
    ),
    const HabitItem(
      id: 'quran_wird',
      title: "الورد القرآني اليومي",
      description: "تلاوة وتدبر لصفحات مباركة من كتاب الله",
      category: HabitCategory.quran,
    ),
    const HabitItem(
      id: 'fasting_sunnah',
      title: "صيام مستحب",
      description: "صيام الاثنين أو الخميس أو الأيام البيض لمن استطاع",
      category: HabitCategory.fasting,
    ),
  ];

  String _getTodayKey() => DateFormat('yyyy-MM-dd').format(DateTime.now());

  Future<List<HabitItem>> _loadCustomHabits(SharedPreferences prefs) async {
    final json = prefs.getString(_prefKeyCustomHabits);
    if (json == null || json.isEmpty) return [];
    try {
      final List<dynamic> decoded = jsonDecode(json);
      return decoded
          .map((e) => HabitItem.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _saveCustomHabits(
    SharedPreferences prefs,
    List<HabitItem> customs,
  ) async {
    final encoded = jsonEncode(customs.map((h) => h.toJson()).toList());
    await prefs.setString(_prefKeyCustomHabits, encoded);
  }

  @override
  Future<DailyHabitsState> getDailyHabits() async {
    final prefs = await SharedPreferences.getInstance();
    final todayKey = _getTodayKey();
    final savedJson = prefs.getString('$_prefKeyHabitsPrefix$todayKey');
    final customHabits = await _loadCustomHabits(prefs);

    final allHabits = [..._defaultHabits, ...customHabits];

    List<HabitItem> habits;
    if (savedJson != null && savedJson.isNotEmpty) {
      final List<dynamic> decoded = jsonDecode(savedJson);
      final savedMap = {for (var it in decoded) it['id']: it['isCompleted']};
      habits = allHabits.map((def) {
        return def.copyWith(
          isCompleted: savedMap[def.id] as bool? ?? false,
        );
      }).toList();
    } else {
      habits = allHabits;
    }

    final streak = prefs.getInt(_prefKeyStreak) ?? 0;
    return DailyHabitsState(
      dateKey: todayKey,
      habits: habits,
      streakDays: streak,
    );
  }

  @override
  Future<void> toggleHabit(String habitId) async {
    final prefs = await SharedPreferences.getInstance();
    final todayState = await getDailyHabits();
    final todayKey = _getTodayKey();

    final updatedHabits = todayState.habits.map((item) {
      if (item.id == habitId) {
        return item.copyWith(isCompleted: !item.isCompleted);
      }
      return item;
    }).toList();

    final encoded = jsonEncode(updatedHabits.map((h) => h.toJson()).toList());
    await prefs.setString('$_prefKeyHabitsPrefix$todayKey', encoded);

    final completed = updatedHabits.where((h) => h.isCompleted).length;
    if (completed >= 5) {
      final lastDate = prefs.getString(_prefKeyLastCompletedDate);
      if (lastDate != todayKey) {
        final currentStreak = prefs.getInt(_prefKeyStreak) ?? 0;
        await prefs.setInt(_prefKeyStreak, currentStreak + 1);
        await prefs.setString(_prefKeyLastCompletedDate, todayKey);
      }
    }
  }

  @override
  Future<void> addCustomHabit(HabitItem habit) async {
    final prefs = await SharedPreferences.getInstance();
    final customs = await _loadCustomHabits(prefs);
    customs.add(habit.copyWith(isCustom: true, category: HabitCategory.custom));
    await _saveCustomHabits(prefs, customs);
  }

  @override
  Future<void> deleteCustomHabit(String habitId) async {
    final prefs = await SharedPreferences.getInstance();
    final customs = await _loadCustomHabits(prefs);
    customs.removeWhere((h) => h.id == habitId);
    await _saveCustomHabits(prefs, customs);
  }
}
