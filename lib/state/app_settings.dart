import '../core/app_strings.dart';

/// App-level settings, persisted in the Drift `settings` KV table (spec 3.3).
class AppSettings {
  final CommunicationStyle style;
  final String userName;
  final int netIncomeCents; // optional, for savings coach
  final String currency; // ISO code, e.g. EUR
  final String currencySymbol;
  final String locale; // de / en
  final bool onboardingDone;
  final int monthlySavingGoalCents;
  final String? pinHash;
  final bool biometricEnabled;

  const AppSettings({
    this.style = CommunicationStyle.serious,
    this.userName = '',
    this.netIncomeCents = 0,
    this.currency = 'EUR',
    this.currencySymbol = '€',
    this.locale = 'de',
    this.onboardingDone = false,
    this.monthlySavingGoalCents = 0,
    this.pinHash,
    this.biometricEnabled = false,
  });

  AppStrings get strings => AppStrings(style);

  AppSettings copyWith({
    CommunicationStyle? style,
    String? userName,
    int? netIncomeCents,
    String? currency,
    String? currencySymbol,
    String? locale,
    bool? onboardingDone,
    int? monthlySavingGoalCents,
    String? pinHash,
    bool clearPin = false,
    bool? biometricEnabled,
  }) {
    return AppSettings(
      style: style ?? this.style,
      userName: userName ?? this.userName,
      netIncomeCents: netIncomeCents ?? this.netIncomeCents,
      currency: currency ?? this.currency,
      currencySymbol: currencySymbol ?? this.currencySymbol,
      locale: locale ?? this.locale,
      onboardingDone: onboardingDone ?? this.onboardingDone,
      monthlySavingGoalCents: monthlySavingGoalCents ?? this.monthlySavingGoalCents,
      pinHash: clearPin ? null : (pinHash ?? this.pinHash),
      biometricEnabled: biometricEnabled ?? this.biometricEnabled,
    );
  }

  Map<String, String> toMap() => {
        'style': style.name,
        'userName': userName,
        'netIncomeCents': '$netIncomeCents',
        'currency': currency,
        'currencySymbol': currencySymbol,
        'locale': locale,
        'onboardingDone': onboardingDone ? '1' : '0',
        'monthlySavingGoalCents': '$monthlySavingGoalCents',
        'pinHash': ?pinHash,
        'biometricEnabled': biometricEnabled ? '1' : '0',
      };

  static AppSettings fromMap(Map<String, String> m) => AppSettings(
        style: CommunicationStyle.fromName(m['style']),
        userName: m['userName'] ?? '',
        netIncomeCents: int.tryParse(m['netIncomeCents'] ?? '') ?? 0,
        currency: m['currency'] ?? 'EUR',
        currencySymbol: m['currencySymbol'] ?? '€',
        locale: m['locale'] ?? 'de',
        onboardingDone: m['onboardingDone'] == '1',
        monthlySavingGoalCents: int.tryParse(m['monthlySavingGoalCents'] ?? '') ?? 0,
        pinHash: m['pinHash'],
        biometricEnabled: m['biometricEnabled'] == '1',
      );
}
