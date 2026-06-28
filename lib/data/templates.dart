import 'package:drift/drift.dart';

import 'database.dart';

/// A category preset used in onboarding templates (spec 4.4).
class CategorySeed {
  final String name;
  final String icon;
  final int color;
  const CategorySeed(this.name, this.icon, this.color);
}

/// Category templates (spec 4.4). Loading a template only *adds* new
/// categories, it never overwrites existing ones.
class CategoryTemplates {
  CategoryTemplates._();

  static const Map<String, ({String emoji, String title, List<CategorySeed> cats})> all = {
    'household': (
      emoji: '🏠',
      title: 'Standard-Haushalt',
      cats: [
        CategorySeed('Wohnen', '🏠', 0xFFFF6B35),
        CategorySeed('Lebensmittel', '🛒', 0xFF4CAF50),
        CategorySeed('Transport', '🚗', 0xFF42A5F5),
        CategorySeed('Gesundheit', '💊', 0xFFEC407A),
        CategorySeed('Freizeit', '🎉', 0xFFAB47BC),
        CategorySeed('Kleidung', '👕', 0xFF26C6DA),
        CategorySeed('Sparen', '🐷', 0xFF66BB6A),
        CategorySeed('Sonstiges', '📦', 0xFF78909C),
      ],
    ),
    'freelancer': (
      emoji: '💼',
      title: 'Freelancer',
      cats: [
        CategorySeed('Wohnen', '🏠', 0xFFFF6B35),
        CategorySeed('Lebensmittel', '🛒', 0xFF4CAF50),
        CategorySeed('Transport', '🚗', 0xFF42A5F5),
        CategorySeed('Büromaterial', '🖇️', 0xFF8D6E63),
        CategorySeed('Software/Abos', '💻', 0xFF5C6BC0),
        CategorySeed('Steuerrücklage', '🧾', 0xFFEF5350),
        CategorySeed('Fortbildung', '📚', 0xFFAB47BC),
        CategorySeed('Kundenessen', '🍽️', 0xFFFFB300),
      ],
    ),
    'family': (
      emoji: '👨‍👩‍👧',
      title: 'Familie',
      cats: [
        CategorySeed('Wohnen', '🏠', 0xFFFF6B35),
        CategorySeed('Lebensmittel', '🛒', 0xFF4CAF50),
        CategorySeed('Kinder', '🧒', 0xFFEC407A),
        CategorySeed('Schule/Kita', '🎒', 0xFF42A5F5),
        CategorySeed('Spielzeug', '🧸', 0xFFFFB300),
        CategorySeed('Familienurlaub', '🏖️', 0xFF26C6DA),
        CategorySeed('Taschengeld', '🪙', 0xFF66BB6A),
        CategorySeed('Gesundheit', '💊', 0xFFAB47BC),
      ],
    ),
    'student': (
      emoji: '🎓',
      title: 'Student',
      cats: [
        CategorySeed('Miete/WG', '🏠', 0xFFFF6B35),
        CategorySeed('Lebensmittel', '🛒', 0xFF4CAF50),
        CategorySeed('Uni', '🎓', 0xFF42A5F5),
        CategorySeed('Party', '🍻', 0xFFAB47BC),
        CategorySeed('Streaming', '📺', 0xFFEC407A),
        CategorySeed('Nebenjob', '💼', 0xFF66BB6A),
      ],
    ),
    'traveler': (
      emoji: '🌍',
      title: 'Vielreisender',
      cats: [
        CategorySeed('Wohnen', '🏠', 0xFFFF6B35),
        CategorySeed('Lebensmittel', '🛒', 0xFF4CAF50),
        CategorySeed('Hotels', '🏨', 0xFF42A5F5),
        CategorySeed('Flüge', '✈️', 0xFF26C6DA),
        CategorySeed('Restaurants', '🍽️', 0xFFFFB300),
        CategorySeed('Reiseversicherung', '🛡️', 0xFFEF5350),
        CategorySeed('Fremdwährung', '💱', 0xFFAB47BC),
      ],
    ),
  };

  /// Adds categories of [templateKey] that don't already exist (by name).
  static Future<void> apply(AppDatabase db, String templateKey) async {
    final tpl = all[templateKey];
    if (tpl == null) return;
    final existing = (await db.getCategories()).map((c) => c.name.toLowerCase()).toSet();
    for (final c in tpl.cats) {
      if (existing.contains(c.name.toLowerCase())) continue;
      await db.insertCategory(CategoriesCompanion.insert(
        name: c.name,
        icon: Value(c.icon),
        color: Value(c.color),
        templateGroup: Value(templateKey),
      ));
    }
  }
}
