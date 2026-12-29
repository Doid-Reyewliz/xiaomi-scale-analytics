// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../domain/entities/enums.dart';

/// Complete RU / EN localization dictionary wired to [MaterialApp.supportedLocales]
/// and user-selected [AppSettingsData.localeCode].
class AppLocalizations {
  const AppLocalizations(this.locale);

  final Locale locale;

  bool get isRu => locale.languageCode.toLowerCase() == 'ru';

  static AppLocalizations of(BuildContext context) {
    final locale = Localizations.maybeLocaleOf(context) ?? const Locale('en');
    return AppLocalizations(locale);
  }

  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ru'),
  ];

  // Navigation & screen titles
  String get navDashboard => isRu ? 'Дашборд' : 'Dashboard';
  String get navLiveCapture => isRu ? 'Весы' : 'Live Capture';
  String get navAnalytics => isRu ? 'Аналитика' : 'Analytics';
  String get navExport => isRu ? 'Экспорт' : 'Export';
  String get navProfile => isRu ? 'Профиль' : 'Profile';

  // Common actions
  String get cancel => isRu ? 'Отмена' : 'Cancel';
  String get save => isRu ? 'Сохранить' : 'Save';
  String get delete => isRu ? 'Удалить' : 'Delete';

  // Norm statuses
  String normLabel(NormStatus status) => switch (status) {
    NormStatus.low => isRu ? 'Низкий' : 'Low',
    NormStatus.normal => isRu ? 'Норма' : 'Normal',
    NormStatus.high => isRu ? 'Высокий' : 'High',
    NormStatus.veryHigh => isRu ? 'Очень высокий' : 'Very High',
  };

  // Dashboard
  String get latestWeight => isRu ? 'Последний вес' : 'Latest Weight';
  String get sevenDayDelta => isRu ? 'За 7 дней' : '7-Day Delta';
  String get vsGoal => isRu ? 'до цели' : 'vs goal';
  String get weightOnlyEstimated =>
      isRu ? 'Только вес (оценка BIA)' : 'Weight-only (estimated BIA)';
  String get metricBmi => isRu ? 'ИМТ (BMI)' : 'BMI';
  String get metricBodyFat => isRu ? 'Жир тела' : 'Body Fat';
  String get metricMuscleMass => isRu ? 'Мышцы' : 'Muscle Mass';
  String get metricWater => isRu ? 'Вода %' : 'Water %';
  String get metricVisceralFat => isRu ? 'Висц. жир' : 'Visceral Fat';
  String get metricBoneMass => isRu ? 'Кости' : 'Bone Mass';
  String get metricBmr => isRu ? 'Обмен (BMR)' : 'BMR';
  String get metricTodayActivity => isRu ? 'Сон и шаги' : 'Steps & Sleep';
  String get todayTag => isRu ? 'Сегодня' : 'Today';
  String get connectHcHint =>
      isRu ? 'Подкл. Health Connect' : 'Sync Health Connect';
  String get welcomeTitle => isRu
      ? 'Добро пожаловать в Xiaomi Scale Analytics'
      : 'Welcome to Xiaomi Scale Analytics';
  String get welcomeSubtitle => isRu
      ? 'Создайте профиль, чтобы отслеживать вес и состав тела.'
      : 'Create a user profile to start tracking weight and body composition.';
  String get createProfile => isRu ? 'Создать профиль' : 'Create Profile';
  String noMeasurementsFor(String name) =>
      isRu ? 'Нет замеров для $name' : 'No Measurements for $name';
  String get stepOnScaleHint => isRu
      ? 'Встаньте на весы Xiaomi на вкладке «Весы», чтобы записать первый замер.'
      : 'Step on your Xiaomi scale in Live Capture to record your first weigh-in.';
  String get startWeighIn => isRu ? 'Начать взвешивание' : 'Start Weigh-In';

  // Live Capture
  String get readyToScan => isRu ? 'Готов к сканированию' : 'Ready to Scan';
  String get scanningForScale =>
      isRu ? 'Поиск весов Xiaomi...' : 'Scanning for Xiaomi Scale...';
  String get weighingInProgress => isRu ? 'Взвешивание...' : 'Weighing...';
  String get weightStabilized =>
      isRu ? 'Вес зафиксирован' : 'Weight Stabilized';
  String get measuringImpedance =>
      isRu ? 'Измерение импеданса...' : 'Measuring Impedance...';
  String get measurementComplete =>
      isRu ? 'Измерение завершено' : 'Measurement Complete';
  String get steppedOffScale =>
      isRu ? 'Вы сошли с весов' : 'Stepped Off Scale';
  String get stabilized => isRu ? 'Стабильно' : 'Stabilized';
  String get unstabilized => isRu ? 'Нестабильно' : 'Unstabilized';
  String get noImpedance => isRu ? 'Нет импеданса' : 'No Impedance';
  String get startScan => isRu ? 'Начать поиск' : 'Start Scan';
  String get stopScan => isRu ? 'Остановить' : 'Stop Scan';
  String get retryScan => isRu ? 'Повторить поиск' : 'Retry Scan';
  String get newWeighIn => isRu ? 'Новый замер' : 'New Weigh-In';
  String get viewDashboard => isRu ? 'К дашборду' : 'View Dashboard';
  String get scaleBindkey => isRu ? 'Ключ весов' : 'Scale Bindkey';
  String get noProfileWarning => isRu
      ? 'Нет активного профиля. Замеры не будут сохранены.'
      : 'No active profile. Measurements will not be saved.';
  String get slowScanHint => isRu
      ? 'Долго нет сигнала: встаньте босиком на весы, чтобы разбудить Bluetooth, или проверьте ключ шифрования S400.'
      : 'No signal yet: step barefoot onto the scale to wake Bluetooth, or check your S400 bindkey.';
  String get blePermissionHint => isRu
      ? 'Проверьте, что Bluetooth включён и приложению выданы разрешения на поиск устройств поблизости.'
      : 'Check that Bluetooth is turned on and nearby-device permissions are granted.';
  String get impedanceWaitHint => isRu
      ? 'Не сходите с весов — до 5 сек (иначе сохранится только вес).'
      : 'Stay still — up to 5s (falls back to weight-only).';
  String get committedBreakdownTitle =>
      isRu ? 'Замер сохранён' : 'Weigh-In Committed';
  String get liveWeightSemantics =>
      isRu ? 'Текущий вес на весах' : 'Live scale weight';
  String committedWeightAnnouncement(String weightText) => isRu
      ? 'Измерение завершено и сохранено: $weightText'
      : 'Measurement complete and saved: $weightText';

  // Body composition detail disclosure
  String get normRangeLabel => isRu ? 'Норма' : 'Target Range';
  String get estimatedWithoutImpedance => isRu
      ? 'Оценка без импеданса — встаньте босиком для точного BIA.'
      : 'Estimated without impedance — step barefoot for full BIA.';
  String get expandMetricHint =>
      isRu ? 'Показать детали показателя' : 'Show metric details';
  String get collapseMetricHint =>
      isRu ? 'Скрыть детали показателя' : 'Hide metric details';

  // Analytics
  String get weekly => isRu ? 'Неделя' : 'Weekly';
  String get monthly => isRu ? 'Месяц' : 'Monthly';
  String get noActiveProfile =>
      isRu ? 'Нет активного профиля' : 'No Active Profile';
  String get noMeasurementsYet =>
      isRu ? 'Пока нет замеров' : 'No Measurements Yet';
  String get goToProfile => isRu ? 'К профилю' : 'Go to Profile';
  String get startLiveCapture =>
      isRu ? 'Перейти к весам' : 'Start Live Capture';
  String get weightChartWeekly => isRu
      ? 'Вес и 7-дневное скользящее среднее'
      : 'Weight & 7-Day Moving Average';
  String get weightChartMonthly => isRu
      ? 'Вес и 30-дневное скользящее среднее'
      : 'Weight & 30-Day Moving Average';
  String get compositionChartTitle => isRu
      ? 'Процент жира и мышечная масса'
      : 'Body Fat % vs Muscle Mass';
  String get legendWeight => isRu ? 'Вес' : 'Weight';
  String get legendMovingAvg => isRu ? 'Скольз. среднее' : 'Moving Avg';
  String get movingAvgShort => isRu ? 'Средн.' : 'Avg';
  String get legendBodyFat => isRu ? 'Жир %' : 'Body Fat %';
  String get legendMuscleMass => isRu ? 'Мышцы' : 'Muscle Mass';
  String get weeklySummary => isRu ? 'Итоги недели' : 'Weekly Summary';
  String get monthlySummary => isRu
      ? 'Итоги месяца (30 дней)'
      : 'Monthly Summary (30-Day Dynamics)';
  String get insightsTitle => isRu ? 'Выводы' : 'Insights';
  String get avgLabel => isRu ? 'Средний' : 'Average';
  String get minMaxLabel => isRu ? 'Мин / Макс' : 'Min / Max';
  String get vsLastWeek => isRu ? 'К прошлой нед.' : 'vs Last Week';
  String get measurementsLabel => isRu ? 'Замеры' : 'Measurements';
  String get inspectPreviousPoint =>
      isRu ? 'Предыдущая точка' : 'Previous data point';
  String get inspectNextPoint =>
      isRu ? 'Следующая точка' : 'Next data point';
  String get inspectClear =>
      isRu ? 'Сбросить выбор точки' : 'Clear selected point';
  String get inspectHint => isRu
      ? 'Нажмите на график или используйте стрелки для выбора замера'
      : 'Drag across chart or use arrows to inspect each weigh-in';
  String get singlePointHint => isRu
      ? 'Добавьте ещё один замер, чтобы увидеть тренд и скользящее среднее.'
      : 'Add another weigh-in to reveal your trend line and moving average delta.';
  String pointOfTotal(int current, int total) => isRu
      ? 'Точка $current из $total'
      : 'Point $current of $total';

  // Export
  String get reportPeriod => isRu ? 'Период отчёта' : 'Report Period';
  String reportPreviewFor(String name) =>
      isRu ? 'Предпросмотр ($name)' : 'Report Preview ($name)';
  String get averageWeight => isRu ? 'Средний вес' : 'Average Weight';
  String get rangeLabel => isRu ? 'Диапазон' : 'Range';
  String get avgStepsPerDay => isRu ? 'Шаги / день' : 'Avg Steps / Day';
  String get avgSleep => isRu ? 'Сон / ночь' : 'Avg Sleep';
  String get exportCsv => isRu ? 'Экспорт CSV' : 'Export CSV';
  String get exportPdf => isRu ? 'Экспорт PDF' : 'Export PDF';
  String get share => isRu ? 'Поделиться' : 'Share';
  String get saveToFiles => isRu ? 'Сохранить' : 'Save to Files';
  String get syncHealthConnect =>
      isRu ? 'Синхронизировать' : 'Sync to Health Connect';
  String get connectAndSync =>
      isRu ? 'Подключить и синхр.' : 'Connect & Sync';
  String get grantSleepStepsSync =>
      isRu ? 'Выдать сон/шаги и синхр.' : 'Grant Sleep & Steps + Sync';
  String get hcSettings =>
      isRu ? 'Настройки Health Connect' : 'Health Connect Settings';

  // Profile & Settings
  String get appSettings => isRu ? 'Настройки приложения' : 'App Settings';
  String get themeLabel => isRu ? 'Тема' : 'Theme';
  String get themeSystem => isRu ? 'Системная' : 'System';
  String get themeLight => isRu ? 'Светлая' : 'Light';
  String get themeDark => isRu ? 'Тёмная' : 'Dark';
  String get unitsLabel => isRu ? 'Единицы веса' : 'Weight Unit';
  String get languageLabel => isRu ? 'Язык' : 'Language';
  String get completionSound =>
      isRu ? 'Звук завершения замера' : 'Completion Sound';
  String allProfilesCount(int n) =>
      isRu ? 'Все профили ($n)' : 'All Profiles ($n)';
  String get addProfile => isRu ? 'Добавить профиль' : 'Add Profile';
  String get uploadAvatar => isRu ? 'Загрузить фото' : 'Upload Photo';
  String get changeAvatar => isRu ? 'Сменить фото' : 'Change Photo';
  String get removeAvatar => isRu ? 'Удалить фото' : 'Remove Photo';
  String get avatarUpdated => isRu ? 'Аватар обновлён' : 'Avatar updated';
  String get avatarRemoved => isRu ? 'Аватар удалён' : 'Avatar removed';
  String get avatarPickerUnavailable => isRu
      ? 'Выбор фото доступен на Android-устройствах'
      : 'Photo picker is only available on Android devices';

  // History & Manual Entry
  String get historyTitle => isRu ? 'История измерений' : 'Measurement History';
  String get addManualWeighIn =>
      isRu ? 'Добавить замер вручную' : 'Add Manual Weigh-In';
  String get manualWeighIn => isRu ? 'Ручной ввод' : 'Manual Entry';
  String get noHistoryYet =>
      isRu ? 'История измерений пока пуста.' : 'No measurements recorded yet.';
  String get deleteMeasurement =>
      isRu ? 'Удалить измерение?' : 'Delete Measurement?';
  String get deleteConfirmBody => isRu
      ? 'Замер будет удалён, а недельная и месячная статистика пересчитана.'
      : 'This measurement will be deleted and weekly/monthly stats will be recalculated.';
  String get reassignProfile =>
      isRu ? 'Перенести в другой профиль' : 'Reassign to Profile';
  String get recalculateHistory =>
      isRu ? 'Пересчитать историю' : 'Recalculate History';
  String get recalculatePromptTitle => isRu
      ? 'Пересчитать историю измерений?'
      : 'Recalculate Measurement History?';
  String get recalculatePromptBody => isRu
      ? 'Вы изменили параметры профиля (рост, пол или дату рождения). Пересчитать BMI, % жира, мышцы и статистику для всех прошлых замеров?'
      : 'You updated height, gender, or birthdate. Recalculate BMI, body fat, muscle mass, and stats for all past measurements?';

  // Backup & Restore
  String get backupRestoreTitle =>
      isRu ? 'Резервная копия (JSON)' : 'Backup & Restore (JSON)';
  String get backupRestoreSubtitle => isRu
      ? 'Экспорт всей базы (профили и замеры) в JSON или восстановление из файла.'
      : 'Export all profiles and measurements to JSON or restore from a backup file.';
  String get includeScaleKeys =>
      isRu ? 'Включить ключи весов (Bindkey)' : 'Include scale bindkeys';
  String get exportBackup => isRu ? 'Создать бэкап' : 'Export Backup';
  String get restoreBackup => isRu ? 'Восстановить' : 'Restore Backup';
  String get restoreConfirmTitle =>
      isRu ? 'Восстановить из резервной копии?' : 'Restore from JSON Backup?';
  String get restoreConfirmBody => isRu
      ? 'Текущие локальные данные (профили, замеры и статистика) будут заменены данными из выбранного JSON-файла.'
      : 'Current local profiles, measurements, and stats will be replaced with the selected JSON backup file.';
  String get restoreAction => isRu ? 'Восстановить' : 'Restore';

  // Multi-user auto-match
  String get chooseProfileTitle =>
      isRu ? 'Кому сохранить замер?' : 'Assign Weigh-In to Profile';
}
