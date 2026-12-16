// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'باقي';

  @override
  String get appNameSub => 'BAQY';

  @override
  String get tabHome => 'الرئيسية';

  @override
  String get tabGoals => 'الأهداف';

  @override
  String get tabAppointments => 'المواعيد';

  @override
  String get tabDebts => 'الديون';

  @override
  String get signInTitle => 'أهلاً بيك في Baqy';

  @override
  String get signInSubtitle => 'سجّل دخولك وابدأ تتابع مصاريفك بصوتك';

  @override
  String get signInWithGoogle => 'الدخول بحساب جوجل';

  @override
  String get signInError => 'مقدرتش أسجّلك، جرّب تاني';

  @override
  String get privacyLine =>
      'بياناتك ومصاريفك بتتحفظ بأمان ومرتبطة بحساب الجيميل بتاعك لحمايتها، ومحدش بيحفظ صوتك أو كلامك.';

  @override
  String get settingsTitle => 'الإعدادات';

  @override
  String get languageLabel => 'اللغة';

  @override
  String get langArabic => 'عربي';

  @override
  String get langEnglish => 'English';

  @override
  String get budgetForMonth => 'ميزانية شهر';

  @override
  String get edit => 'تعديل';

  @override
  String get privacyTitle => 'خصوصيتك';

  @override
  String get privacyDescription =>
      'بياناتك ومصاريفك بتتحفظ بأمان ومرتبطة بحساب الجيميل بتاعك لحمايتها وتقدر تسترجعها في أي وقت لو غيرت تليفونك، ومفيش أي حد يقدر يطّلع على بياناتك ومصاريفك.';

  @override
  String get backupCardTitle => 'النسخة الاحتياطية';

  @override
  String backupLastBackup(String dateTime) {
    return 'آخر نسخة: $dateTime';
  }

  @override
  String get backupNoBackupYet => 'لسه مفيش نسخة';

  @override
  String get backupSaveNow => 'احفظ دلوقتي';

  @override
  String get backupRestore => 'استرجاع';

  @override
  String get backupSavedSuccess => 'تم حفظ النسخة';

  @override
  String get backupSaveFailed => 'مقدرتش أحفظ النسخة، جرّب تاني';

  @override
  String get backupRestoreSuccess => 'تم استرجاع بياناتك';

  @override
  String get backupRestoreFailed => 'مقدرتش أسترجع بياناتك، جرّب تاني';

  @override
  String get backupNotFound => 'مفيش نسخة محفوظة';

  @override
  String get backupNewerVersionError => 'النسخة دي من إصدار أحدث، حدّث التطبيق';

  @override
  String get backupFoundDialogTitle => 'لقينا نسخة احتياطية';

  @override
  String backupFoundDialogBody(String dateTime) {
    return 'لقينا بيانات محفوظة على حسابك (آخر تحديث $dateTime). تحب نسترجعها؟';
  }

  @override
  String get backupStartFresh => 'ابدأ من جديد';

  @override
  String get backupConfirmStartFreshTitle => 'متأكد؟';

  @override
  String get backupConfirmStartFreshBody =>
      'النسخة القديمة هتتبدّل لما التطبيق يحفظ نسخة جديدة.';

  @override
  String get backupBack => 'رجوع';

  @override
  String get backupRestoringProgress => 'بنسترجع بياناتك...';

  @override
  String get backupManualRestoreTitle => 'استرجاع النسخة؟';

  @override
  String get backupManualRestoreBody =>
      'اللي على الموبايل ده هيتبدّل بآخر نسخة محفوظة على حسابك.';

  @override
  String get dbKeyErrorDialogTitle => 'مش قادرين نفتح بياناتك على الموبايل ده';

  @override
  String get dbKeyErrorDialogBody =>
      'لو عندك نسخة احتياطية على حسابك تقدر تسترجعها. بياناتك القديمة على الموبايل مش هتتمسح.';

  @override
  String get dbKeyErrorRestoreButton => 'استرجاع من النسخة الاحتياطية';

  @override
  String get dbKeyErrorLaterButton => 'لاحقاً';

  @override
  String get dbKeyErrorRestoreFailed =>
      'مقدرتش أسترجع بياناتك دلوقتي. تأكد من الاتصال بالإنترنت وحاول تاني.';

  @override
  String get dbKeyErrorRetryButton => 'حاول تاني';

  @override
  String get dbKeyErrorBackToSignInButton => 'الرجوع لتسجيل الدخول';

  @override
  String get feedbackTitle => 'ابعتلنا رأيك';

  @override
  String get feedbackDescription =>
      'عندك فكرة أو مشكلة؟ ابعتهالنا عشان نحسّن التطبيق.';

  @override
  String get gmail => 'جيميل';

  @override
  String get whatsapp => 'واتساب';

  @override
  String get signOut => 'تسجيل الخروج';

  @override
  String get madeBy => 'صُنع بواسطة محمد إبراهيم';

  @override
  String get currencyEgp => 'جنيه';

  @override
  String get goodMorning => 'صباح الخير';

  @override
  String get goodEvening => 'مساء الخير';

  @override
  String get save => 'حفظ';

  @override
  String get cancel => 'إلغاء';

  @override
  String get delete => 'حذف';

  @override
  String get confirm => 'تأكيد';

  @override
  String get addExpense => 'إضافة مصاريف';

  @override
  String get recentExpenses => 'آخر المصاريف';

  @override
  String get remaining => 'المتبقي';

  @override
  String get spent => 'صرفت';

  @override
  String get totalBudget => 'الميزانية';

  @override
  String get savings => 'تحويش';

  @override
  String get debt => 'ديون';

  @override
  String get monthJan => 'يناير';

  @override
  String get monthFeb => 'فبراير';

  @override
  String get monthMar => 'مارس';

  @override
  String get monthApr => 'أبريل';

  @override
  String get monthMay => 'مايو';

  @override
  String get monthJun => 'يونيو';

  @override
  String get monthJul => 'يوليو';

  @override
  String get monthAug => 'أغسطس';

  @override
  String get monthSep => 'سبتمبر';

  @override
  String get monthOct => 'أكتوبر';

  @override
  String get monthNov => 'نوفمبر';

  @override
  String get monthDec => 'ديسمبر';

  @override
  String get backupDataUpdatedSnackbar => 'تم تحديث بياناتك';

  @override
  String get backupConflictDialogTitle => 'في تعارض في البيانات';

  @override
  String get backupConflictDialogBody =>
      'في تعديلات على الموبايل ده ومش اتحفظت، وفي نسخة أحدث على حسابك. تحب تحتفظ بإيه؟';

  @override
  String get backupConflictKeepLocal => 'اللي على الموبايل ده';

  @override
  String get backupConflictKeepCloud => 'النسخة اللي على الحساب';

  @override
  String get refreshOffline => 'مفيش اتصال، اتعرضت البيانات اللي على الموبايل';

  @override
  String get refreshFailed => 'مقدرتش أحدّث، جرّب تاني';

  @override
  String get exportPdfTooltip => 'تصدير كملف PDF';

  @override
  String get exportPdfSemantics => 'تصدير تفاصيل الشهر كملف PDF';

  @override
  String get exportExcelTooltip => 'تصدير كملف Excel';

  @override
  String get exportExcelSemantics => 'تصدير تفاصيل الشهر كملف Excel';

  @override
  String get exportNoOperationsSnackbar => 'مفيش عمليات في الشهر ده';

  @override
  String get exportFailedSnackbar => 'مقدرتش أجهّز الملف، جرّب تاني';

  @override
  String get exportSummaryTitle => 'ملخص الشهر';

  @override
  String get exportTotalExpenses => 'إجمالي المصاريف';

  @override
  String get exportTotalIncome => 'إجمالي الدخل';

  @override
  String get exportMonthBudget => 'ميزانية الشهر';

  @override
  String get exportRemainingAmount => 'المبلغ المتبقي';

  @override
  String get exportOperationsCount => 'عدد العمليات';

  @override
  String get exportCreatedAt => 'تاريخ الإنشاء';

  @override
  String get exportSheetSummary => 'ملخص';

  @override
  String get exportSheetOperations => 'العمليات';

  @override
  String get exportChartCategoryExpenses => 'توزيع المصاريف حسب التصنيف';

  @override
  String get exportChartDailyExpenses => 'المصاريف اليومية خلال الشهر';

  @override
  String get exportChartCategoryPercentage => 'نسبة كل تصنيف من المصاريف';

  @override
  String get exportColCategory => 'التصنيف';

  @override
  String get exportColOperationsCount => 'عدد العمليات';

  @override
  String get exportColTotal => 'الإجمالي';

  @override
  String get exportColPercentage => 'النسبة';

  @override
  String get exportColDate => 'التاريخ';

  @override
  String get exportColDay => 'اليوم';

  @override
  String get exportColTime => 'الوقت';

  @override
  String get exportColDescription => 'البيان / الملاحظة';

  @override
  String get exportColType => 'النوع';

  @override
  String get exportColAmount => 'المبلغ';

  @override
  String get exportTypeExpense => 'مصروف';

  @override
  String get exportTypeIncome => 'دخل';

  @override
  String get exportTypeSaving => 'تحويش';

  @override
  String exportPageOf(String current, String total) {
    return 'صفحة $current من $total';
  }

  @override
  String get daySaturday => 'السبت';

  @override
  String get daySunday => 'الأحد';

  @override
  String get dayMonday => 'الاثنين';

  @override
  String get dayTuesday => 'الثلاثاء';

  @override
  String get dayWednesday => 'الأربعاء';

  @override
  String get dayThursday => 'الخميس';

  @override
  String get dayFriday => 'الجمعة';

  @override
  String get exportDownloadButton => 'تحميل على الهاتف';

  @override
  String get exportShareButton => 'مشاركة الملف';

  @override
  String get exportSavedSuccess => 'تم حفظ الملف في مجلد التنزيلات (Downloads)';

  @override
  String get exportVisualChart => 'التمثيل البياني';

  @override
  String get exportTotalLabel => 'الإجمالي العام';

  @override
  String shortcutExpenseRecordedSingle(String amount, String category) {
    return 'تم تسجيل $amount جنيه في $category';
  }

  @override
  String shortcutExpenseRecordedMultiple(int count, String amount) {
    return 'تم تسجيل $count مصاريف بقيمة $amount جنيه';
  }

  @override
  String get undo => 'تراجع';

  @override
  String get shortcutVoiceRecord => 'تسجيل بالصوت';

  @override
  String get voiceConnectionError => 'تعذر الاتصال، حاول تاني';

  @override
  String get voiceSaveError => 'تعذر حفظ المصروف، حاول تاني';

  @override
  String get retry => 'إعادة المحاولة';

  @override
  String get debtLabel => 'دين';

  @override
  String debtMovementLent(String personName) {
    return 'سلّفت $personName';
  }

  @override
  String debtMovementBorrowed(String personName) {
    return 'استلفت من $personName';
  }

  @override
  String debtMovementRepaid(String personName) {
    return 'سدّدت لـ$personName';
  }

  @override
  String debtMovementReceived(String personName) {
    return '$personName سدّد لك';
  }

  @override
  String get debtLockedMessage =>
      'المعاملة دي مسجّلة كدين، لإدارتها روح لصفحة الديون';

  @override
  String get debtMovementCardTitle => 'حركة الديون';

  @override
  String get debtSummaryLent => 'سلّفت';

  @override
  String get debtSummaryBorrowed => 'استلفت';

  @override
  String get debtSummaryRepaid => 'سدّدت';

  @override
  String get debtSummaryReceivedBack => 'اتسدّد لي';

  @override
  String get debtSummaryNet => 'الصافي';

  @override
  String get monthMoneySummaryTitle => 'فلوسك الشهر ده';

  @override
  String get expectedIncomeSwitchSubscriptions => 'اشتراكات';

  @override
  String get expectedIncomeSwitchExpectedIncome => 'دخل متوقع';

  @override
  String expectedIncomeYearExpectedTitle(String year) {
    return 'متوقع تقبضه في $year';
  }

  @override
  String expectedIncomeSourcesCount(String count) {
    return '$count مصادر';
  }

  @override
  String get expectedIncomeSourcesCountOne => 'مصدر واحد';

  @override
  String get expectedIncomePlanningNote =>
      'للتخطيط بس. المتبقي مش بيتغيّر غير لما تدوس «استلمت».';

  @override
  String get expectedIncomeComingSoon => 'الجاي قريب';

  @override
  String get expectedIncomeReceivedButton => 'استلمت';

  @override
  String get expectedIncomeAddButton => '+ ضيف دخل متوقع';

  @override
  String get expectedIncomeNewTitle => 'دخل متوقع جديد';

  @override
  String get expectedIncomeEditTitle => 'تعديل دخل متوقع';

  @override
  String get expectedIncomeNameLabel => 'الاسم';

  @override
  String get expectedIncomeNameHint => 'مثلاً: إيجار الشقة';

  @override
  String get expectedIncomeAmountLabel => 'المبلغ';

  @override
  String get expectedIncomeFrequencyLabel => 'بيجي كل';

  @override
  String get expectedIncomeFreqMonthly => 'كل شهر';

  @override
  String get expectedIncomeFreqQuarterly => 'كل 3 شهور';

  @override
  String get expectedIncomeFreqSemiannual => 'كل 6 شهور';

  @override
  String get expectedIncomeFreqYearly => 'كل سنة';

  @override
  String get expectedIncomeFreqOnce => 'مرة واحدة';

  @override
  String get expectedIncomeFirstDueLabel => 'ميعاد الاستلام';

  @override
  String get expectedIncomeRemindMe => 'ذكّرني';

  @override
  String get expectedIncomeRemindOptional => 'اختياري، تقدر تقفله';

  @override
  String get expectedIncomeOffsetOnDay => 'يوم الميعاد';

  @override
  String get expectedIncomeOffsetOneDay => 'قبلها بيوم';

  @override
  String get expectedIncomeOffsetThreeDays => 'قبلها بـ 3 أيام';

  @override
  String get expectedIncomeMenuEdit => 'تعديل';

  @override
  String get expectedIncomeMenuSkip => 'تخطّي هذه المرة';

  @override
  String get expectedIncomeMenuDelete => 'حذف';

  @override
  String get expectedIncomeOverdueOneDay => 'متأخر يوم';

  @override
  String get expectedIncomeOverdueTwoDays => 'متأخر يومين';

  @override
  String expectedIncomeOverdueFewDays(String days) {
    return 'متأخر $days أيام';
  }

  @override
  String expectedIncomeOverdueManyDays(String days) {
    return 'متأخر $days يوم';
  }

  @override
  String get expectedIncomeDueToday => 'النهاردة';

  @override
  String get expectedIncomeDueTomorrow => 'بكرة';

  @override
  String expectedIncomeDueInDays(String days) {
    return 'بعد $days أيام';
  }

  @override
  String get expectedIncomeReceiveDateLabel => 'تاريخ الاستلام';

  @override
  String expectedIncomeRemainingPreview(String fromAmount, String toAmount) {
    return 'المتبقي هيبقى من $fromAmount إلى $toAmount';
  }

  @override
  String get expectedIncomeConfirmReceive => 'تأكيد الاستلام';

  @override
  String get expectedIncomeNotYet => 'لسه';

  @override
  String get expectedIncomeEmptyTitle => 'خطّط لدخلك المتوقع';

  @override
  String get expectedIncomeEmptySubtitle =>
      'سجّل الإيجارات أو الدفعات اللي جايالك عشان تتابعها في السنة كلها، ومن غير ما تغيّر المتبقي غير لما تستلمها.';

  @override
  String get expectedIncomeDeleteTitle => 'حذف الدخل المتوقع؟';

  @override
  String get expectedIncomeDeleteMessage =>
      'هيتشال من المواعيد الجاية بس، وأي دخل اتسجّل قبل كده هيفضل زي ما هو.';

  @override
  String get expectedIncomeLockedMessage =>
      'المعاملة دي جاية من الدخل المتوقع، لإدارتها روح لصفحة المواعيد';

  @override
  String get expectedIncomeGoToAppointments => 'الذهاب إلى صفحة المواعيد';

  @override
  String get expectedIncomeReceivedSectionTitle => 'اتستلم';

  @override
  String get expectedIncomeArchiveSectionTitle => 'سجل السنة';

  @override
  String get expectedIncomeSkippedBadge => 'تم التخطّي';

  @override
  String expectedIncomeReceivedSuccess(String name) {
    return 'تم تسجيل استلام $name';
  }

  @override
  String get expectedIncomeNameRequired => 'من فضلك اكتب الاسم';

  @override
  String get expectedIncomeAmountRequired => 'من فضلك اكتب مبلغ صحيح';

  @override
  String expectedIncomeComingInMonth(String monthName) {
    return 'جاي في $monthName';
  }

  @override
  String get exportCategoryIncome => 'دخل';

  @override
  String get exportColPersonName => 'الاسم';

  @override
  String get exportDebtExcludedNote => 'مش محسوب ضمن المصاريف';

  @override
  String get exportDebtNoticeTitle =>
      'تنبيه: القسم ده خاص بحركة الديون بس (ليا وعليا)';

  @override
  String get exportDebtNoticeBody =>
      'البيانات دي بتوضح الفلوس اللي سلّفتها أو استلفتها أو سدّدتها أو اتسدّدت لك بس، ومش محسوبة ضمن مصاريف الشهر.';

  @override
  String get monthDebtSubtitleOne => 'حركة واحدة · مش داخلة في إجمالي المصاريف';

  @override
  String get monthDebtSubtitleTwo => 'حركتان · مش داخلة في إجمالي المصاريف';

  @override
  String monthDebtSubtitleFew(String count) {
    return '$count حركات · مش داخلة في إجمالي المصاريف';
  }

  @override
  String monthDebtSubtitleMany(String count) {
    return '$count حركة · مش داخلة في إجمالي المصاريف';
  }

  @override
  String get monthDebtOpenDebtsButton => 'افتح صفحة الديون';

  @override
  String get firebaseInitError => 'في مشكلة في الاتصال بالخدمة، حاول تاني';

  @override
  String get firebaseInitRetryButton => 'حاول تاني';

  @override
  String get gamaeyaTitle => 'الجمعيات';

  @override
  String get gamaeyaSettingsSubtitle => 'تنظيم جمعياتك وأقساطها الشهرية';

  @override
  String get gamaeyaEmptyTitle => 'لسه مفيش جمعيات';

  @override
  String get gamaeyaEmptySubtitle =>
      'سجّل جمعياتك هنا عشان تتابع أقساطها وميعاد القبض بسهولة.';

  @override
  String get gamaeyaAddButton => 'إضافة جمعية';

  @override
  String gamaeyaPaidProgress(String paid, String total) {
    return 'دفعت $paid من $total قسط';
  }

  @override
  String gamaeyaRemainingInstallments(String count) {
    return 'الأقساط المتبقية: $count';
  }

  @override
  String gamaeyaRemainingToPay(String amount) {
    return 'المتبقي للدفع: $amount جنيه';
  }

  @override
  String gamaeyaPayoutMonth(String monthYear) {
    return 'شهر القبض: $monthYear';
  }

  @override
  String get gamaeyaCompletedBadge => 'مكتملة';

  @override
  String get gamaeyaAddTitle => 'جمعية جديدة';

  @override
  String get gamaeyaEditTitle => 'تعديل الجمعية';

  @override
  String get gamaeyaNameLabel => 'اسم الجمعية';

  @override
  String get gamaeyaNameHint => 'مثلاً: جمعية الشغل';

  @override
  String get gamaeyaMonthlyAmountLabel => 'القسط الشهري';

  @override
  String get gamaeyaTotalMonthsLabel => 'عدد الشهور';

  @override
  String get gamaeyaPayoutTurnLabel => 'دوري في القبض';

  @override
  String get gamaeyaStartDateLabel => 'تاريخ البداية';

  @override
  String get gamaeyaPayoutAmountLabel => 'مبلغ القبض';

  @override
  String get gamaeyaNameRequired => 'برجاء إدخال اسم الجمعية';

  @override
  String get gamaeyaAmountInvalid => 'برجاء إدخال مبلغ صحيح أكبر من الصفر';

  @override
  String get gamaeyaMonthsInvalid => 'عدد الشهور يجب أن يكون 1 على الأقل';

  @override
  String gamaeyaPayoutTurnInvalid(String total) {
    return 'دور القبض يجب أن يكون بين 1 و $total';
  }

  @override
  String get gamaeyaMonthsLessThanPaid =>
      'عدد الشهور أقل من الأقساط المدفوعة بالفعل';

  @override
  String get gamaeyaSavedSuccessTitle => 'تم حفظ الجمعية بنجاح';

  @override
  String gamaeyaSavedSuccessSubtitle(String name) {
    return 'تم إضافة $name إلى قائمة الجمعيات';
  }

  @override
  String get gamaeyaUpdatedSuccessTitle => 'تم تعديل الجمعية بنجاح';

  @override
  String gamaeyaUpdatedSuccessSubtitle(String name) {
    return 'تم تحديث بيانات $name';
  }

  @override
  String get gamaeyaSaveError => 'حدث خطأ أثناء الحفظ';

  @override
  String gamaeyaPayoutAmountSummary(String amount) {
    return 'مبلغ القبض: $amount جنيه';
  }

  @override
  String get gamaeyaMonthsSectionTitle => 'الأقساط الشهرية';

  @override
  String gamaeyaMonthTurnLabel(String monthNumber, String monthYear) {
    return 'شهر $monthNumber · $monthYear';
  }

  @override
  String get gamaeyaStatusPaid => 'مدفوع';

  @override
  String get gamaeyaStatusUnpaid => 'غير مدفوع';

  @override
  String get gamaeyaPayoutMarker => 'شهر القبض';

  @override
  String get gamaeyaPayInstallmentButton => 'دفعت القسط';

  @override
  String get gamaeyaReceivePayoutButton => 'قبضت الجمعية';

  @override
  String get gamaeyaPayoutReceivedBadge => 'تم القبض';

  @override
  String get gamaeyaPayConfirmTitle => 'تأكيد دفع القسط';

  @override
  String gamaeyaPayConfirmMessage(String monthNumber, String amount) {
    return 'تسجيل قسط شهر $monthNumber بمبلغ $amount جنيه؟ مش هتقدر تعدّله أو تمسحه بعد كده.';
  }

  @override
  String get gamaeyaPaySuccessTitle => 'تم تسجيل القسط بنجاح';

  @override
  String gamaeyaPaySuccessSubtitle(String amount) {
    return 'تم خصم $amount جنيه وتسجيله تحت تصنيف «جمعيات»';
  }

  @override
  String get gamaeyaDuplicatePaymentMessage => 'تم دفع قسط هذا الشهر بالفعل';

  @override
  String get gamaeyaPayoutSuccessTitle => 'مبروك! تم تسجيل قبض الجمعية';

  @override
  String gamaeyaPayoutSuccessSubtitle(String amount) {
    return 'تم إضافة $amount جنيه إلى رصيد الشهر';
  }

  @override
  String get gamaeyaPayoutAlreadyReceivedMessage =>
      'تم تسجيل قبض هذه الجمعية بالفعل';

  @override
  String get gamaeyaDeleteDisabledReason =>
      'لا يمكن حذف الجمعية بعد دفع قسط واحد على الأقل للحفاظ على سجل المصاريف.';

  @override
  String get gamaeyaDeleteConfirmTitle => 'حذف الجمعية؟';

  @override
  String gamaeyaDeleteConfirmMessage(String name) {
    return 'هل أنت متأكد من حذف $name؟ أي معاملات مسجلة بالفعل ستبقى كما هي.';
  }

  @override
  String get gamaeyaDeletedSuccessTitle => 'تم حذف الجمعية';

  @override
  String gamaeyaDeletedSuccessSubtitle(String name) {
    return 'تم حذف $name بنجاح';
  }

  @override
  String get gamaeyaNoneAvailable => 'مفيش جمعيات متاحة';

  @override
  String get gamaeyaSelectLabel => 'اختر الجمعية';

  @override
  String get gamaeyaSelectionRequiredError => 'من فضلك اختر الجمعية';

  @override
  String gamaeyaAmountMismatchError(
    String monthlyAmount,
    String enteredAmount,
  ) {
    return 'قسط الجمعية $monthlyAmount جنيه، ومينفعش تسجّل $enteredAmount';
  }

  @override
  String get gamaeyaLockedExpenseMessage =>
      'قسط الجمعية مقفول ومينفعش يتعدّل أو يتمسح';

  @override
  String get gamaeyaGoToGamaeyas => 'الذهاب إلى صفحة الجمعيات';

  @override
  String get gamaeyaCannotChangeCategoryToGamaeya =>
      'مينفعش تغيّر تصنيف مصروف قديم إلى جمعيات';

  @override
  String get gamaeyaEndDateLabel => 'نهاية الجمعية';

  @override
  String gamaeyaEndMonthSummary(String monthYear) {
    return 'النهاية: $monthYear';
  }

  @override
  String get gamaeyaAlreadyPaidThisMonthError =>
      'لا يمكنك دفع قسطين في نفس الشهر';

  @override
  String gamaeyaInstallmentNotDueYetError(String monthYear) {
    return 'لا يمكنك دفع قسط شهر $monthYear قبل ما يبدأ';
  }

  @override
  String gamaeyaInstallmentStartsInMonth(String monthYear) {
    return 'يتفعل في شهر $monthYear';
  }

  @override
  String gamaeyaPayoutNotDueYetError(String monthYear) {
    return 'ميعاد قبض الجمعية لسه مجاش، هيتفعل في شهر $monthYear';
  }

  @override
  String gamaeyaPayoutStartsInMonth(String monthYear) {
    return 'يتفعل في شهر $monthYear';
  }

  @override
  String get gamaeyaRemindTitle => 'ذكّرني قبل القبض';

  @override
  String get gamaeyaRemindSubtitle => 'تذكير قبل ميعاد قبض الجمعية، تقدر تقفله';

  @override
  String gamaeyaPayoutDateSummary(String date) {
    return 'ميعاد القبض المتوقع: $date';
  }

  @override
  String get gamaeyaCancelledBadge => 'ملغية';

  @override
  String get gamaeyaSettledBadge => 'اكتملت';

  @override
  String gamaeyaUnpaidAfterPayoutNotice(String count, String amount) {
    return 'لسه عليك $count قسط ($amount جنيه)';
  }

  @override
  String get gamaeyaCannotCancelAfterPayoutError =>
      'مينفعش تلغي الجمعية بعد ما قبضتها ولسه عليك أقساط';

  @override
  String get gamaeyaPayoutConfirmTitle => 'تأكيد قبض الجمعية';

  @override
  String gamaeyaPayoutConfirmMessage(String amount, String monthYear) {
    return 'تأكيد استلام قبض الجمعية بمبلغ $amount جنيه عن شهر $monthYear؟ هيتم إضافته لدخل الشهر ده ومش هتقدر تعدّله أو تمسحه.';
  }

  @override
  String get gamaeyaPayoutConfirmButton => 'تأكيد القبض';

  @override
  String get gamaeyaPayoutNotYetButton => 'لسه';

  @override
  String get gamaeyaCancelButton => 'إلغاء الجمعية';

  @override
  String get gamaeyaCancelConfirmTitle => 'إلغاء الجمعية؟';

  @override
  String get gamaeyaCancelConfirmMessage =>
      'لو ألغيت الجمعية، الأقساط الجاية هتتوقف، وكل اللي اتدفع أو اتقبض بالفعل هيفضل زي ما هو. الإلغاء نهائي ومش هتقدر ترجّعها تاني.';

  @override
  String get gamaeyaCancelConfirmAction => 'تأكيد الإلغاء';

  @override
  String get gamaeyaCancelBackAction => 'تراجع';

  @override
  String get gamaeyaCancelledSuccessTitle => 'تم إلغاء الجمعية';

  @override
  String gamaeyaCancelledSuccessSubtitle(String name) {
    return 'تم إلغاء $name مع الحفاظ على كل المعاملات المسجلة';
  }

  @override
  String get signInLoading => 'جاري تسجيل الدخول...';

  @override
  String get signInLoadingSubtitle => 'جاري الاتصال وتجهيز حسابك...';

  @override
  String get insufficientBalanceTitle => 'المبلغ أكبر من الإجمالي المتوفر';

  @override
  String insufficientBalanceMessage(String requested, String available) {
    return 'مينفعش تخصم $requested جنيه لأن الإجمالي المتوفر معاك حالياً $available جنيه بس.';
  }

  @override
  String insufficientBalanceZeroMessage(String requested) {
    return 'مينفعش تخصم $requested جنيه لأن الإجمالي المتوفر معاك حالياً 0 جنيه. ضيف ميزانية أو دخل الأول.';
  }

  @override
  String insufficientBalanceGamaeyaMessage(String requested, String available) {
    return 'مينفعش تسدد قسط الجمعية ($requested جنيه) لأن الإجمالي المتوفر معاك حالياً $available جنيه بس.';
  }

  @override
  String get okGotIt => 'تمام، فهمت';

  @override
  String get forgotPinButton => 'نسيت رمز المرور؟';

  @override
  String get forgotPinVerifying => 'جاري التحقق...';

  @override
  String get forgotPinTitle => 'إعادة تعيين رمز المرور';

  @override
  String get forgotPinConfirmMessage =>
      'لتعيين رمز مرور جديد، يلزم التحقق من هويتك عبر نفس حساب جوجل المسجل حالياً على الجهاز:';

  @override
  String get forgotPinConfirmNote =>
      'بعد التحقق بنجاح ستتمكن من اختيار رمز مرور جديد على جهازك مباشرة.';

  @override
  String get forgotPinVerifyAction => 'التحقق عبر جوجل';

  @override
  String get forgotPinNotSignedInMessage =>
      'لا يمكن إعادة تعيين رمز المرور بدون تسجيل الدخول بحساب جوجل المرتبط بالتطبيق.';

  @override
  String get forgotPinSignInAction => 'تسجيل الدخول';

  @override
  String get forgotPinCancelledError =>
      'تم إلغاء التحقق. لم يتم تغيير رمز المرور.';

  @override
  String get forgotPinAccountMismatchError =>
      'الحساب المختار مختلف عن الحساب المسجل حالياً. يُرجى اختيار نفس حساب جوجل.';

  @override
  String get forgotPinFailedError =>
      'تعذر التحقق من حساب جوجل. يُرجى التحقق من الإنترنت والمحاولة مرة أخرى.';

  @override
  String get forgotPinErrorTitle => 'تعذر التحقق من الحساب';

  @override
  String get resetPinEnterNewTitle => 'أدخل رمز المرور الجديد';

  @override
  String get resetPinConfirmNewTitle => 'تأكيد رمز المرور الجديد';

  @override
  String get resetPinEnterNewSubtitle =>
      'اختر رمزاً مكوّناً من 4 أرقام لفتح التطبيق';

  @override
  String get resetPinConfirmNewSubtitle => 'أعد كتابة الرمز نفسه للتأكيد';

  @override
  String get resetPinMismatchError => 'الرمز غير متطابق، حاول مرة أخرى';

  @override
  String get forgotPinOk => 'حسناً';

  @override
  String get deleteAccountTitle => 'حذف الحساب وكل بياناتي';

  @override
  String get deleteAccountSubtitle =>
      'مسح الحساب والنسخة الاحتياطية وكل البيانات نهائياً';

  @override
  String get deleteAccountDialogTitle => 'حذف الحساب نهائياً؟';

  @override
  String get deleteAccountDialogBody =>
      'لما تحذف حسابك، هيتم مسح الحاجات دي نهائياً:\n• النسخة الاحتياطية على السحابة\n• ربط حساب جوجل بالتطبيق\n• كل البيانات على الموبايل (المصاريف، الدخل، الديون، الأهداف، الجمعية، الاشتراكات، الإعدادات، ورمز المرور PIN)\n\nالإجراء ده نهائي ومش هينفع ترجع فيه.';

  @override
  String get deleteAccountTypeHint => 'اكتب كلمة \"حذف\" للتأكيد';

  @override
  String get deleteAccountConfirmButton => 'حذف الحساب نهائياً';

  @override
  String get deleteAccountProgress => 'جاري حذف الحساب وكل البيانات...';

  @override
  String get deleteAccountOfflineError => 'محتاج إنترنت علشان تحذف الحساب';

  @override
  String get deleteAccountReauthCancelled =>
      'تم إلغاء التحقق. لم يتم حذف الحساب.';

  @override
  String get deleteAccountReauthMismatch =>
      'الحساب المختار مختلف عن الحساب المسجل حالياً. يُرجى اختيار نفس حساب جوجل.';

  @override
  String get deleteAccountReauthFailed =>
      'تعذر التحقق من حساب جوجل. لم يتم حذف الحساب.';

  @override
  String get deleteAccountBackupFailed =>
      'تعذر حذف النسخة الاحتياطية من السحابة. تقدر تحاول تاني.';

  @override
  String get deleteAccountAuthFailed =>
      'تعذر حذف الحساب. تأكد من الإنترنت وحاول تاني.';

  @override
  String get deleteAccountSuccess => 'تم حذف حسابك وكل بياناتك بنجاح';

  @override
  String get gamaeyaEditTooltip => 'تعديل الجمعية';

  @override
  String get gamaeyaPaidFieldsLockedNote =>
      'اتقفلوا بعد ما دفعت أول قسط علشان حساباتك ماتتلخبطش.';

  @override
  String get gamaeyaPayoutReceivedTurnLockedNote =>
      'القبض اتسجّل كدخل فعلي، فمينفعش تغيّر دوره.';

  @override
  String get voiceServiceBusyError =>
      'الخدمة مشغولة دلوقتي. جرّب بعد شوية، أو سجّل يدوي.';

  @override
  String get voiceRemainingFifteenSeconds => 'باقي 15 ثانية';

  @override
  String get voiceStoppedAtTwoMinutes => 'وقفنا التسجيل عند دقيقتين';

  @override
  String get voiceDailyLimitReached =>
      'خلّصت تسجيلاتك الصوتية النهارده 🎙️ تقدر تسجّل يدوي دلوقتي، والصوت بيرجع بكره.';

  @override
  String get voiceAddManuallyButton => 'سجّل يدوي';

  @override
  String get voiceOkButton => 'موافق';

  @override
  String get voiceRemainingTwoHint => 'باقيلك 2 تسجيل صوتي النهارده';

  @override
  String get voiceRemainingOneHint => 'باقيلك تسجيل صوتي واحد النهارده';

  @override
  String get aboutAppTitle => 'عن التطبيق';

  @override
  String get aboutDeveloperCredit => 'تطوير: محمد إبراهيم عبد الغني';

  @override
  String get aboutSupportEmailLabel => 'تواصل مع الدعم';

  @override
  String get aboutPrivacyPolicy => 'سياسة الخصوصية';

  @override
  String get aboutDeleteAccountData => 'حذف الحساب والبيانات';

  @override
  String get aboutOpenLinkError => 'تعذر فتح الرابط';
}
