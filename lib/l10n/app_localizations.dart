import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In ar, this message translates to:
  /// **'باقي'**
  String get appTitle;

  /// No description provided for @appNameSub.
  ///
  /// In ar, this message translates to:
  /// **'BAQY'**
  String get appNameSub;

  /// No description provided for @tabHome.
  ///
  /// In ar, this message translates to:
  /// **'الرئيسية'**
  String get tabHome;

  /// No description provided for @tabGoals.
  ///
  /// In ar, this message translates to:
  /// **'الأهداف'**
  String get tabGoals;

  /// No description provided for @tabAppointments.
  ///
  /// In ar, this message translates to:
  /// **'المواعيد'**
  String get tabAppointments;

  /// No description provided for @tabDebts.
  ///
  /// In ar, this message translates to:
  /// **'الديون'**
  String get tabDebts;

  /// No description provided for @signInTitle.
  ///
  /// In ar, this message translates to:
  /// **'أهلاً بيك في Baqy'**
  String get signInTitle;

  /// No description provided for @signInSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'سجّل دخولك وابدأ تتابع مصاريفك بصوتك'**
  String get signInSubtitle;

  /// No description provided for @signInWithGoogle.
  ///
  /// In ar, this message translates to:
  /// **'الدخول بحساب جوجل'**
  String get signInWithGoogle;

  /// No description provided for @signInError.
  ///
  /// In ar, this message translates to:
  /// **'مقدرتش أسجّلك، جرّب تاني'**
  String get signInError;

  /// No description provided for @privacyLine.
  ///
  /// In ar, this message translates to:
  /// **'بياناتك ومصاريفك بتتحفظ بأمان ومرتبطة بحساب الجيميل بتاعك لحمايتها، ومحدش بيحفظ صوتك أو كلامك.'**
  String get privacyLine;

  /// No description provided for @settingsTitle.
  ///
  /// In ar, this message translates to:
  /// **'الإعدادات'**
  String get settingsTitle;

  /// No description provided for @languageLabel.
  ///
  /// In ar, this message translates to:
  /// **'اللغة'**
  String get languageLabel;

  /// No description provided for @langArabic.
  ///
  /// In ar, this message translates to:
  /// **'عربي'**
  String get langArabic;

  /// No description provided for @langEnglish.
  ///
  /// In ar, this message translates to:
  /// **'English'**
  String get langEnglish;

  /// No description provided for @budgetForMonth.
  ///
  /// In ar, this message translates to:
  /// **'ميزانية شهر'**
  String get budgetForMonth;

  /// No description provided for @edit.
  ///
  /// In ar, this message translates to:
  /// **'تعديل'**
  String get edit;

  /// No description provided for @privacyTitle.
  ///
  /// In ar, this message translates to:
  /// **'خصوصيتك'**
  String get privacyTitle;

  /// No description provided for @privacyDescription.
  ///
  /// In ar, this message translates to:
  /// **'بياناتك ومصاريفك بتتحفظ بأمان ومرتبطة بحساب الجيميل بتاعك لحمايتها وتقدر تسترجعها في أي وقت لو غيرت تليفونك، ومفيش أي حد يقدر يطّلع على بياناتك ومصاريفك.'**
  String get privacyDescription;

  /// No description provided for @backupCardTitle.
  ///
  /// In ar, this message translates to:
  /// **'النسخة الاحتياطية'**
  String get backupCardTitle;

  /// No description provided for @backupLastBackup.
  ///
  /// In ar, this message translates to:
  /// **'آخر نسخة: {dateTime}'**
  String backupLastBackup(String dateTime);

  /// No description provided for @backupNoBackupYet.
  ///
  /// In ar, this message translates to:
  /// **'لسه مفيش نسخة'**
  String get backupNoBackupYet;

  /// No description provided for @backupSaveNow.
  ///
  /// In ar, this message translates to:
  /// **'احفظ دلوقتي'**
  String get backupSaveNow;

  /// No description provided for @backupRestore.
  ///
  /// In ar, this message translates to:
  /// **'استرجاع'**
  String get backupRestore;

  /// No description provided for @backupSavedSuccess.
  ///
  /// In ar, this message translates to:
  /// **'تم حفظ النسخة'**
  String get backupSavedSuccess;

  /// No description provided for @backupSaveFailed.
  ///
  /// In ar, this message translates to:
  /// **'مقدرتش أحفظ النسخة، جرّب تاني'**
  String get backupSaveFailed;

  /// No description provided for @backupRestoreSuccess.
  ///
  /// In ar, this message translates to:
  /// **'تم استرجاع بياناتك'**
  String get backupRestoreSuccess;

  /// No description provided for @backupRestoreFailed.
  ///
  /// In ar, this message translates to:
  /// **'مقدرتش أسترجع بياناتك، جرّب تاني'**
  String get backupRestoreFailed;

  /// No description provided for @backupNotFound.
  ///
  /// In ar, this message translates to:
  /// **'مفيش نسخة محفوظة'**
  String get backupNotFound;

  /// No description provided for @backupNewerVersionError.
  ///
  /// In ar, this message translates to:
  /// **'النسخة دي من إصدار أحدث، حدّث التطبيق'**
  String get backupNewerVersionError;

  /// No description provided for @backupFoundDialogTitle.
  ///
  /// In ar, this message translates to:
  /// **'لقينا نسخة احتياطية'**
  String get backupFoundDialogTitle;

  /// No description provided for @backupFoundDialogBody.
  ///
  /// In ar, this message translates to:
  /// **'لقينا بيانات محفوظة على حسابك (آخر تحديث {dateTime}). تحب نسترجعها؟'**
  String backupFoundDialogBody(String dateTime);

  /// No description provided for @backupStartFresh.
  ///
  /// In ar, this message translates to:
  /// **'ابدأ من جديد'**
  String get backupStartFresh;

  /// No description provided for @backupConfirmStartFreshTitle.
  ///
  /// In ar, this message translates to:
  /// **'متأكد؟'**
  String get backupConfirmStartFreshTitle;

  /// No description provided for @backupConfirmStartFreshBody.
  ///
  /// In ar, this message translates to:
  /// **'النسخة القديمة هتتبدّل لما التطبيق يحفظ نسخة جديدة.'**
  String get backupConfirmStartFreshBody;

  /// No description provided for @backupBack.
  ///
  /// In ar, this message translates to:
  /// **'رجوع'**
  String get backupBack;

  /// No description provided for @backupRestoringProgress.
  ///
  /// In ar, this message translates to:
  /// **'بنسترجع بياناتك...'**
  String get backupRestoringProgress;

  /// No description provided for @backupManualRestoreTitle.
  ///
  /// In ar, this message translates to:
  /// **'استرجاع النسخة؟'**
  String get backupManualRestoreTitle;

  /// No description provided for @backupManualRestoreBody.
  ///
  /// In ar, this message translates to:
  /// **'اللي على الموبايل ده هيتبدّل بآخر نسخة محفوظة على حسابك.'**
  String get backupManualRestoreBody;

  /// No description provided for @dbKeyErrorDialogTitle.
  ///
  /// In ar, this message translates to:
  /// **'مش قادرين نفتح بياناتك على الموبايل ده'**
  String get dbKeyErrorDialogTitle;

  /// No description provided for @dbKeyErrorDialogBody.
  ///
  /// In ar, this message translates to:
  /// **'لو عندك نسخة احتياطية على حسابك تقدر تسترجعها. بياناتك القديمة على الموبايل مش هتتمسح.'**
  String get dbKeyErrorDialogBody;

  /// No description provided for @dbKeyErrorRestoreButton.
  ///
  /// In ar, this message translates to:
  /// **'استرجاع من النسخة الاحتياطية'**
  String get dbKeyErrorRestoreButton;

  /// No description provided for @dbKeyErrorLaterButton.
  ///
  /// In ar, this message translates to:
  /// **'لاحقاً'**
  String get dbKeyErrorLaterButton;

  /// No description provided for @dbKeyErrorRestoreFailed.
  ///
  /// In ar, this message translates to:
  /// **'مقدرتش أسترجع بياناتك دلوقتي. تأكد من الاتصال بالإنترنت وحاول تاني.'**
  String get dbKeyErrorRestoreFailed;

  /// No description provided for @dbKeyErrorRetryButton.
  ///
  /// In ar, this message translates to:
  /// **'حاول تاني'**
  String get dbKeyErrorRetryButton;

  /// No description provided for @dbKeyErrorBackToSignInButton.
  ///
  /// In ar, this message translates to:
  /// **'الرجوع لتسجيل الدخول'**
  String get dbKeyErrorBackToSignInButton;

  /// No description provided for @feedbackTitle.
  ///
  /// In ar, this message translates to:
  /// **'ابعتلنا رأيك'**
  String get feedbackTitle;

  /// No description provided for @feedbackDescription.
  ///
  /// In ar, this message translates to:
  /// **'عندك فكرة أو مشكلة؟ ابعتهالنا عشان نحسّن التطبيق.'**
  String get feedbackDescription;

  /// No description provided for @gmail.
  ///
  /// In ar, this message translates to:
  /// **'جيميل'**
  String get gmail;

  /// No description provided for @whatsapp.
  ///
  /// In ar, this message translates to:
  /// **'واتساب'**
  String get whatsapp;

  /// No description provided for @signOut.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل الخروج'**
  String get signOut;

  /// No description provided for @madeBy.
  ///
  /// In ar, this message translates to:
  /// **'صُنع بواسطة محمد إبراهيم'**
  String get madeBy;

  /// No description provided for @currencyEgp.
  ///
  /// In ar, this message translates to:
  /// **'جنيه'**
  String get currencyEgp;

  /// No description provided for @goodMorning.
  ///
  /// In ar, this message translates to:
  /// **'صباح الخير'**
  String get goodMorning;

  /// No description provided for @goodEvening.
  ///
  /// In ar, this message translates to:
  /// **'مساء الخير'**
  String get goodEvening;

  /// No description provided for @save.
  ///
  /// In ar, this message translates to:
  /// **'حفظ'**
  String get save;

  /// No description provided for @cancel.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء'**
  String get cancel;

  /// No description provided for @delete.
  ///
  /// In ar, this message translates to:
  /// **'حذف'**
  String get delete;

  /// No description provided for @confirm.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد'**
  String get confirm;

  /// No description provided for @addExpense.
  ///
  /// In ar, this message translates to:
  /// **'إضافة مصاريف'**
  String get addExpense;

  /// No description provided for @recentExpenses.
  ///
  /// In ar, this message translates to:
  /// **'آخر المصاريف'**
  String get recentExpenses;

  /// No description provided for @remaining.
  ///
  /// In ar, this message translates to:
  /// **'المتبقي'**
  String get remaining;

  /// No description provided for @spent.
  ///
  /// In ar, this message translates to:
  /// **'صرفت'**
  String get spent;

  /// No description provided for @totalBudget.
  ///
  /// In ar, this message translates to:
  /// **'الميزانية'**
  String get totalBudget;

  /// No description provided for @savings.
  ///
  /// In ar, this message translates to:
  /// **'تحويش'**
  String get savings;

  /// No description provided for @debt.
  ///
  /// In ar, this message translates to:
  /// **'ديون'**
  String get debt;

  /// No description provided for @monthJan.
  ///
  /// In ar, this message translates to:
  /// **'يناير'**
  String get monthJan;

  /// No description provided for @monthFeb.
  ///
  /// In ar, this message translates to:
  /// **'فبراير'**
  String get monthFeb;

  /// No description provided for @monthMar.
  ///
  /// In ar, this message translates to:
  /// **'مارس'**
  String get monthMar;

  /// No description provided for @monthApr.
  ///
  /// In ar, this message translates to:
  /// **'أبريل'**
  String get monthApr;

  /// No description provided for @monthMay.
  ///
  /// In ar, this message translates to:
  /// **'مايو'**
  String get monthMay;

  /// No description provided for @monthJun.
  ///
  /// In ar, this message translates to:
  /// **'يونيو'**
  String get monthJun;

  /// No description provided for @monthJul.
  ///
  /// In ar, this message translates to:
  /// **'يوليو'**
  String get monthJul;

  /// No description provided for @monthAug.
  ///
  /// In ar, this message translates to:
  /// **'أغسطس'**
  String get monthAug;

  /// No description provided for @monthSep.
  ///
  /// In ar, this message translates to:
  /// **'سبتمبر'**
  String get monthSep;

  /// No description provided for @monthOct.
  ///
  /// In ar, this message translates to:
  /// **'أكتوبر'**
  String get monthOct;

  /// No description provided for @monthNov.
  ///
  /// In ar, this message translates to:
  /// **'نوفمبر'**
  String get monthNov;

  /// No description provided for @monthDec.
  ///
  /// In ar, this message translates to:
  /// **'ديسمبر'**
  String get monthDec;

  /// No description provided for @backupDataUpdatedSnackbar.
  ///
  /// In ar, this message translates to:
  /// **'تم تحديث بياناتك'**
  String get backupDataUpdatedSnackbar;

  /// No description provided for @backupConflictDialogTitle.
  ///
  /// In ar, this message translates to:
  /// **'في تعارض في البيانات'**
  String get backupConflictDialogTitle;

  /// No description provided for @backupConflictDialogBody.
  ///
  /// In ar, this message translates to:
  /// **'في تعديلات على الموبايل ده ومش اتحفظت، وفي نسخة أحدث على حسابك. تحب تحتفظ بإيه؟'**
  String get backupConflictDialogBody;

  /// No description provided for @backupConflictKeepLocal.
  ///
  /// In ar, this message translates to:
  /// **'اللي على الموبايل ده'**
  String get backupConflictKeepLocal;

  /// No description provided for @backupConflictKeepCloud.
  ///
  /// In ar, this message translates to:
  /// **'النسخة اللي على الحساب'**
  String get backupConflictKeepCloud;

  /// No description provided for @refreshOffline.
  ///
  /// In ar, this message translates to:
  /// **'مفيش اتصال، اتعرضت البيانات اللي على الموبايل'**
  String get refreshOffline;

  /// No description provided for @refreshFailed.
  ///
  /// In ar, this message translates to:
  /// **'مقدرتش أحدّث، جرّب تاني'**
  String get refreshFailed;

  /// No description provided for @exportPdfTooltip.
  ///
  /// In ar, this message translates to:
  /// **'تصدير كملف PDF'**
  String get exportPdfTooltip;

  /// No description provided for @exportPdfSemantics.
  ///
  /// In ar, this message translates to:
  /// **'تصدير تفاصيل الشهر كملف PDF'**
  String get exportPdfSemantics;

  /// No description provided for @exportExcelTooltip.
  ///
  /// In ar, this message translates to:
  /// **'تصدير كملف Excel'**
  String get exportExcelTooltip;

  /// No description provided for @exportExcelSemantics.
  ///
  /// In ar, this message translates to:
  /// **'تصدير تفاصيل الشهر كملف Excel'**
  String get exportExcelSemantics;

  /// No description provided for @exportNoOperationsSnackbar.
  ///
  /// In ar, this message translates to:
  /// **'مفيش عمليات في الشهر ده'**
  String get exportNoOperationsSnackbar;

  /// No description provided for @exportFailedSnackbar.
  ///
  /// In ar, this message translates to:
  /// **'مقدرتش أجهّز الملف، جرّب تاني'**
  String get exportFailedSnackbar;

  /// No description provided for @exportSummaryTitle.
  ///
  /// In ar, this message translates to:
  /// **'ملخص الشهر'**
  String get exportSummaryTitle;

  /// No description provided for @exportTotalExpenses.
  ///
  /// In ar, this message translates to:
  /// **'إجمالي المصاريف'**
  String get exportTotalExpenses;

  /// No description provided for @exportTotalIncome.
  ///
  /// In ar, this message translates to:
  /// **'إجمالي الدخل'**
  String get exportTotalIncome;

  /// No description provided for @exportMonthBudget.
  ///
  /// In ar, this message translates to:
  /// **'ميزانية الشهر'**
  String get exportMonthBudget;

  /// No description provided for @exportRemainingAmount.
  ///
  /// In ar, this message translates to:
  /// **'المبلغ المتبقي'**
  String get exportRemainingAmount;

  /// No description provided for @exportOperationsCount.
  ///
  /// In ar, this message translates to:
  /// **'عدد العمليات'**
  String get exportOperationsCount;

  /// No description provided for @exportCreatedAt.
  ///
  /// In ar, this message translates to:
  /// **'تاريخ الإنشاء'**
  String get exportCreatedAt;

  /// No description provided for @exportSheetSummary.
  ///
  /// In ar, this message translates to:
  /// **'ملخص'**
  String get exportSheetSummary;

  /// No description provided for @exportSheetOperations.
  ///
  /// In ar, this message translates to:
  /// **'العمليات'**
  String get exportSheetOperations;

  /// No description provided for @exportChartCategoryExpenses.
  ///
  /// In ar, this message translates to:
  /// **'توزيع المصاريف حسب التصنيف'**
  String get exportChartCategoryExpenses;

  /// No description provided for @exportChartDailyExpenses.
  ///
  /// In ar, this message translates to:
  /// **'المصاريف اليومية خلال الشهر'**
  String get exportChartDailyExpenses;

  /// No description provided for @exportChartCategoryPercentage.
  ///
  /// In ar, this message translates to:
  /// **'نسبة كل تصنيف من المصاريف'**
  String get exportChartCategoryPercentage;

  /// No description provided for @exportColCategory.
  ///
  /// In ar, this message translates to:
  /// **'التصنيف'**
  String get exportColCategory;

  /// No description provided for @exportColOperationsCount.
  ///
  /// In ar, this message translates to:
  /// **'عدد العمليات'**
  String get exportColOperationsCount;

  /// No description provided for @exportColTotal.
  ///
  /// In ar, this message translates to:
  /// **'الإجمالي'**
  String get exportColTotal;

  /// No description provided for @exportColPercentage.
  ///
  /// In ar, this message translates to:
  /// **'النسبة'**
  String get exportColPercentage;

  /// No description provided for @exportColDate.
  ///
  /// In ar, this message translates to:
  /// **'التاريخ'**
  String get exportColDate;

  /// No description provided for @exportColDay.
  ///
  /// In ar, this message translates to:
  /// **'اليوم'**
  String get exportColDay;

  /// No description provided for @exportColTime.
  ///
  /// In ar, this message translates to:
  /// **'الوقت'**
  String get exportColTime;

  /// No description provided for @exportColDescription.
  ///
  /// In ar, this message translates to:
  /// **'البيان / الملاحظة'**
  String get exportColDescription;

  /// No description provided for @exportColType.
  ///
  /// In ar, this message translates to:
  /// **'النوع'**
  String get exportColType;

  /// No description provided for @exportColAmount.
  ///
  /// In ar, this message translates to:
  /// **'المبلغ'**
  String get exportColAmount;

  /// No description provided for @exportTypeExpense.
  ///
  /// In ar, this message translates to:
  /// **'مصروف'**
  String get exportTypeExpense;

  /// No description provided for @exportTypeIncome.
  ///
  /// In ar, this message translates to:
  /// **'دخل'**
  String get exportTypeIncome;

  /// No description provided for @exportTypeSaving.
  ///
  /// In ar, this message translates to:
  /// **'تحويش'**
  String get exportTypeSaving;

  /// No description provided for @exportPageOf.
  ///
  /// In ar, this message translates to:
  /// **'صفحة {current} من {total}'**
  String exportPageOf(String current, String total);

  /// No description provided for @daySaturday.
  ///
  /// In ar, this message translates to:
  /// **'السبت'**
  String get daySaturday;

  /// No description provided for @daySunday.
  ///
  /// In ar, this message translates to:
  /// **'الأحد'**
  String get daySunday;

  /// No description provided for @dayMonday.
  ///
  /// In ar, this message translates to:
  /// **'الاثنين'**
  String get dayMonday;

  /// No description provided for @dayTuesday.
  ///
  /// In ar, this message translates to:
  /// **'الثلاثاء'**
  String get dayTuesday;

  /// No description provided for @dayWednesday.
  ///
  /// In ar, this message translates to:
  /// **'الأربعاء'**
  String get dayWednesday;

  /// No description provided for @dayThursday.
  ///
  /// In ar, this message translates to:
  /// **'الخميس'**
  String get dayThursday;

  /// No description provided for @dayFriday.
  ///
  /// In ar, this message translates to:
  /// **'الجمعة'**
  String get dayFriday;

  /// No description provided for @exportDownloadButton.
  ///
  /// In ar, this message translates to:
  /// **'تحميل على الهاتف'**
  String get exportDownloadButton;

  /// No description provided for @exportShareButton.
  ///
  /// In ar, this message translates to:
  /// **'مشاركة الملف'**
  String get exportShareButton;

  /// No description provided for @exportSavedSuccess.
  ///
  /// In ar, this message translates to:
  /// **'تم حفظ الملف في مجلد التنزيلات (Downloads)'**
  String get exportSavedSuccess;

  /// No description provided for @exportVisualChart.
  ///
  /// In ar, this message translates to:
  /// **'التمثيل البياني'**
  String get exportVisualChart;

  /// No description provided for @exportTotalLabel.
  ///
  /// In ar, this message translates to:
  /// **'الإجمالي العام'**
  String get exportTotalLabel;

  /// No description provided for @shortcutExpenseRecordedSingle.
  ///
  /// In ar, this message translates to:
  /// **'تم تسجيل {amount} جنيه في {category}'**
  String shortcutExpenseRecordedSingle(String amount, String category);

  /// No description provided for @shortcutExpenseRecordedMultiple.
  ///
  /// In ar, this message translates to:
  /// **'تم تسجيل {count} مصاريف بقيمة {amount} جنيه'**
  String shortcutExpenseRecordedMultiple(int count, String amount);

  /// No description provided for @undo.
  ///
  /// In ar, this message translates to:
  /// **'تراجع'**
  String get undo;

  /// No description provided for @shortcutVoiceRecord.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل بالصوت'**
  String get shortcutVoiceRecord;

  /// No description provided for @voiceConnectionError.
  ///
  /// In ar, this message translates to:
  /// **'تعذر الاتصال، حاول تاني'**
  String get voiceConnectionError;

  /// No description provided for @voiceSaveError.
  ///
  /// In ar, this message translates to:
  /// **'تعذر حفظ المصروف، حاول تاني'**
  String get voiceSaveError;

  /// No description provided for @retry.
  ///
  /// In ar, this message translates to:
  /// **'إعادة المحاولة'**
  String get retry;

  /// No description provided for @debtLabel.
  ///
  /// In ar, this message translates to:
  /// **'دين'**
  String get debtLabel;

  /// No description provided for @debtMovementLent.
  ///
  /// In ar, this message translates to:
  /// **'سلّفت {personName}'**
  String debtMovementLent(String personName);

  /// No description provided for @debtMovementBorrowed.
  ///
  /// In ar, this message translates to:
  /// **'استلفت من {personName}'**
  String debtMovementBorrowed(String personName);

  /// No description provided for @debtMovementRepaid.
  ///
  /// In ar, this message translates to:
  /// **'سدّدت لـ{personName}'**
  String debtMovementRepaid(String personName);

  /// No description provided for @debtMovementReceived.
  ///
  /// In ar, this message translates to:
  /// **'{personName} سدّد لك'**
  String debtMovementReceived(String personName);

  /// No description provided for @debtLockedMessage.
  ///
  /// In ar, this message translates to:
  /// **'المعاملة دي مسجّلة كدين، لإدارتها روح لصفحة الديون'**
  String get debtLockedMessage;

  /// No description provided for @debtMovementCardTitle.
  ///
  /// In ar, this message translates to:
  /// **'حركة الديون'**
  String get debtMovementCardTitle;

  /// No description provided for @debtSummaryLent.
  ///
  /// In ar, this message translates to:
  /// **'سلّفت'**
  String get debtSummaryLent;

  /// No description provided for @debtSummaryBorrowed.
  ///
  /// In ar, this message translates to:
  /// **'استلفت'**
  String get debtSummaryBorrowed;

  /// No description provided for @debtSummaryRepaid.
  ///
  /// In ar, this message translates to:
  /// **'سدّدت'**
  String get debtSummaryRepaid;

  /// No description provided for @debtSummaryReceivedBack.
  ///
  /// In ar, this message translates to:
  /// **'اتسدّد لي'**
  String get debtSummaryReceivedBack;

  /// No description provided for @debtSummaryNet.
  ///
  /// In ar, this message translates to:
  /// **'الصافي'**
  String get debtSummaryNet;

  /// No description provided for @monthMoneySummaryTitle.
  ///
  /// In ar, this message translates to:
  /// **'فلوسك الشهر ده'**
  String get monthMoneySummaryTitle;

  /// No description provided for @expectedIncomeSwitchSubscriptions.
  ///
  /// In ar, this message translates to:
  /// **'اشتراكات'**
  String get expectedIncomeSwitchSubscriptions;

  /// No description provided for @expectedIncomeSwitchExpectedIncome.
  ///
  /// In ar, this message translates to:
  /// **'دخل متوقع'**
  String get expectedIncomeSwitchExpectedIncome;

  /// No description provided for @expectedIncomeYearExpectedTitle.
  ///
  /// In ar, this message translates to:
  /// **'متوقع تقبضه في {year}'**
  String expectedIncomeYearExpectedTitle(String year);

  /// No description provided for @expectedIncomeSourcesCount.
  ///
  /// In ar, this message translates to:
  /// **'{count} مصادر'**
  String expectedIncomeSourcesCount(String count);

  /// No description provided for @expectedIncomeSourcesCountOne.
  ///
  /// In ar, this message translates to:
  /// **'مصدر واحد'**
  String get expectedIncomeSourcesCountOne;

  /// No description provided for @expectedIncomePlanningNote.
  ///
  /// In ar, this message translates to:
  /// **'للتخطيط بس. المتبقي مش بيتغيّر غير لما تدوس «استلمت».'**
  String get expectedIncomePlanningNote;

  /// No description provided for @expectedIncomeComingSoon.
  ///
  /// In ar, this message translates to:
  /// **'الجاي قريب'**
  String get expectedIncomeComingSoon;

  /// No description provided for @expectedIncomeReceivedButton.
  ///
  /// In ar, this message translates to:
  /// **'استلمت'**
  String get expectedIncomeReceivedButton;

  /// No description provided for @expectedIncomeAddButton.
  ///
  /// In ar, this message translates to:
  /// **'+ ضيف دخل متوقع'**
  String get expectedIncomeAddButton;

  /// No description provided for @expectedIncomeNewTitle.
  ///
  /// In ar, this message translates to:
  /// **'دخل متوقع جديد'**
  String get expectedIncomeNewTitle;

  /// No description provided for @expectedIncomeEditTitle.
  ///
  /// In ar, this message translates to:
  /// **'تعديل دخل متوقع'**
  String get expectedIncomeEditTitle;

  /// No description provided for @expectedIncomeNameLabel.
  ///
  /// In ar, this message translates to:
  /// **'الاسم'**
  String get expectedIncomeNameLabel;

  /// No description provided for @expectedIncomeNameHint.
  ///
  /// In ar, this message translates to:
  /// **'مثلاً: إيجار الشقة'**
  String get expectedIncomeNameHint;

  /// No description provided for @expectedIncomeAmountLabel.
  ///
  /// In ar, this message translates to:
  /// **'المبلغ'**
  String get expectedIncomeAmountLabel;

  /// No description provided for @expectedIncomeFrequencyLabel.
  ///
  /// In ar, this message translates to:
  /// **'بيجي كل'**
  String get expectedIncomeFrequencyLabel;

  /// No description provided for @expectedIncomeFreqMonthly.
  ///
  /// In ar, this message translates to:
  /// **'كل شهر'**
  String get expectedIncomeFreqMonthly;

  /// No description provided for @expectedIncomeFreqQuarterly.
  ///
  /// In ar, this message translates to:
  /// **'كل 3 شهور'**
  String get expectedIncomeFreqQuarterly;

  /// No description provided for @expectedIncomeFreqSemiannual.
  ///
  /// In ar, this message translates to:
  /// **'كل 6 شهور'**
  String get expectedIncomeFreqSemiannual;

  /// No description provided for @expectedIncomeFreqYearly.
  ///
  /// In ar, this message translates to:
  /// **'كل سنة'**
  String get expectedIncomeFreqYearly;

  /// No description provided for @expectedIncomeFreqOnce.
  ///
  /// In ar, this message translates to:
  /// **'مرة واحدة'**
  String get expectedIncomeFreqOnce;

  /// No description provided for @expectedIncomeFirstDueLabel.
  ///
  /// In ar, this message translates to:
  /// **'ميعاد الاستلام'**
  String get expectedIncomeFirstDueLabel;

  /// No description provided for @expectedIncomeRemindMe.
  ///
  /// In ar, this message translates to:
  /// **'ذكّرني'**
  String get expectedIncomeRemindMe;

  /// No description provided for @expectedIncomeRemindOptional.
  ///
  /// In ar, this message translates to:
  /// **'اختياري، تقدر تقفله'**
  String get expectedIncomeRemindOptional;

  /// No description provided for @expectedIncomeOffsetOnDay.
  ///
  /// In ar, this message translates to:
  /// **'يوم الميعاد'**
  String get expectedIncomeOffsetOnDay;

  /// No description provided for @expectedIncomeOffsetOneDay.
  ///
  /// In ar, this message translates to:
  /// **'قبلها بيوم'**
  String get expectedIncomeOffsetOneDay;

  /// No description provided for @expectedIncomeOffsetThreeDays.
  ///
  /// In ar, this message translates to:
  /// **'قبلها بـ 3 أيام'**
  String get expectedIncomeOffsetThreeDays;

  /// No description provided for @expectedIncomeMenuEdit.
  ///
  /// In ar, this message translates to:
  /// **'تعديل'**
  String get expectedIncomeMenuEdit;

  /// No description provided for @expectedIncomeMenuSkip.
  ///
  /// In ar, this message translates to:
  /// **'تخطّي هذه المرة'**
  String get expectedIncomeMenuSkip;

  /// No description provided for @expectedIncomeMenuDelete.
  ///
  /// In ar, this message translates to:
  /// **'حذف'**
  String get expectedIncomeMenuDelete;

  /// No description provided for @expectedIncomeOverdueOneDay.
  ///
  /// In ar, this message translates to:
  /// **'متأخر يوم'**
  String get expectedIncomeOverdueOneDay;

  /// No description provided for @expectedIncomeOverdueTwoDays.
  ///
  /// In ar, this message translates to:
  /// **'متأخر يومين'**
  String get expectedIncomeOverdueTwoDays;

  /// No description provided for @expectedIncomeOverdueFewDays.
  ///
  /// In ar, this message translates to:
  /// **'متأخر {days} أيام'**
  String expectedIncomeOverdueFewDays(String days);

  /// No description provided for @expectedIncomeOverdueManyDays.
  ///
  /// In ar, this message translates to:
  /// **'متأخر {days} يوم'**
  String expectedIncomeOverdueManyDays(String days);

  /// No description provided for @expectedIncomeDueToday.
  ///
  /// In ar, this message translates to:
  /// **'النهاردة'**
  String get expectedIncomeDueToday;

  /// No description provided for @expectedIncomeDueTomorrow.
  ///
  /// In ar, this message translates to:
  /// **'بكرة'**
  String get expectedIncomeDueTomorrow;

  /// No description provided for @expectedIncomeDueInDays.
  ///
  /// In ar, this message translates to:
  /// **'بعد {days} أيام'**
  String expectedIncomeDueInDays(String days);

  /// No description provided for @expectedIncomeReceiveDateLabel.
  ///
  /// In ar, this message translates to:
  /// **'تاريخ الاستلام'**
  String get expectedIncomeReceiveDateLabel;

  /// No description provided for @expectedIncomeRemainingPreview.
  ///
  /// In ar, this message translates to:
  /// **'المتبقي هيبقى من {fromAmount} إلى {toAmount}'**
  String expectedIncomeRemainingPreview(String fromAmount, String toAmount);

  /// No description provided for @expectedIncomeConfirmReceive.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد الاستلام'**
  String get expectedIncomeConfirmReceive;

  /// No description provided for @expectedIncomeNotYet.
  ///
  /// In ar, this message translates to:
  /// **'لسه'**
  String get expectedIncomeNotYet;

  /// No description provided for @expectedIncomeEmptyTitle.
  ///
  /// In ar, this message translates to:
  /// **'خطّط لدخلك المتوقع'**
  String get expectedIncomeEmptyTitle;

  /// No description provided for @expectedIncomeEmptySubtitle.
  ///
  /// In ar, this message translates to:
  /// **'سجّل الإيجارات أو الدفعات اللي جايالك عشان تتابعها في السنة كلها، ومن غير ما تغيّر المتبقي غير لما تستلمها.'**
  String get expectedIncomeEmptySubtitle;

  /// No description provided for @expectedIncomeDeleteTitle.
  ///
  /// In ar, this message translates to:
  /// **'حذف الدخل المتوقع؟'**
  String get expectedIncomeDeleteTitle;

  /// No description provided for @expectedIncomeDeleteMessage.
  ///
  /// In ar, this message translates to:
  /// **'هيتشال من المواعيد الجاية بس، وأي دخل اتسجّل قبل كده هيفضل زي ما هو.'**
  String get expectedIncomeDeleteMessage;

  /// No description provided for @expectedIncomeLockedMessage.
  ///
  /// In ar, this message translates to:
  /// **'المعاملة دي جاية من الدخل المتوقع، لإدارتها روح لصفحة المواعيد'**
  String get expectedIncomeLockedMessage;

  /// No description provided for @expectedIncomeGoToAppointments.
  ///
  /// In ar, this message translates to:
  /// **'الذهاب إلى صفحة المواعيد'**
  String get expectedIncomeGoToAppointments;

  /// No description provided for @expectedIncomeReceivedSectionTitle.
  ///
  /// In ar, this message translates to:
  /// **'اتستلم'**
  String get expectedIncomeReceivedSectionTitle;

  /// No description provided for @expectedIncomeArchiveSectionTitle.
  ///
  /// In ar, this message translates to:
  /// **'سجل السنة'**
  String get expectedIncomeArchiveSectionTitle;

  /// No description provided for @expectedIncomeSkippedBadge.
  ///
  /// In ar, this message translates to:
  /// **'تم التخطّي'**
  String get expectedIncomeSkippedBadge;

  /// No description provided for @expectedIncomeReceivedSuccess.
  ///
  /// In ar, this message translates to:
  /// **'تم تسجيل استلام {name}'**
  String expectedIncomeReceivedSuccess(String name);

  /// No description provided for @expectedIncomeNameRequired.
  ///
  /// In ar, this message translates to:
  /// **'من فضلك اكتب الاسم'**
  String get expectedIncomeNameRequired;

  /// No description provided for @expectedIncomeAmountRequired.
  ///
  /// In ar, this message translates to:
  /// **'من فضلك اكتب مبلغ صحيح'**
  String get expectedIncomeAmountRequired;

  /// No description provided for @expectedIncomeComingInMonth.
  ///
  /// In ar, this message translates to:
  /// **'جاي في {monthName}'**
  String expectedIncomeComingInMonth(String monthName);

  /// No description provided for @exportCategoryIncome.
  ///
  /// In ar, this message translates to:
  /// **'دخل'**
  String get exportCategoryIncome;

  /// No description provided for @exportColPersonName.
  ///
  /// In ar, this message translates to:
  /// **'الاسم'**
  String get exportColPersonName;

  /// No description provided for @exportDebtExcludedNote.
  ///
  /// In ar, this message translates to:
  /// **'مش محسوب ضمن المصاريف'**
  String get exportDebtExcludedNote;

  /// No description provided for @exportDebtNoticeTitle.
  ///
  /// In ar, this message translates to:
  /// **'تنبيه: القسم ده خاص بحركة الديون بس (ليا وعليا)'**
  String get exportDebtNoticeTitle;

  /// No description provided for @exportDebtNoticeBody.
  ///
  /// In ar, this message translates to:
  /// **'البيانات دي بتوضح الفلوس اللي سلّفتها أو استلفتها أو سدّدتها أو اتسدّدت لك بس، ومش محسوبة ضمن مصاريف الشهر.'**
  String get exportDebtNoticeBody;

  /// No description provided for @monthDebtSubtitleOne.
  ///
  /// In ar, this message translates to:
  /// **'حركة واحدة · مش داخلة في إجمالي المصاريف'**
  String get monthDebtSubtitleOne;

  /// No description provided for @monthDebtSubtitleTwo.
  ///
  /// In ar, this message translates to:
  /// **'حركتان · مش داخلة في إجمالي المصاريف'**
  String get monthDebtSubtitleTwo;

  /// No description provided for @monthDebtSubtitleFew.
  ///
  /// In ar, this message translates to:
  /// **'{count} حركات · مش داخلة في إجمالي المصاريف'**
  String monthDebtSubtitleFew(String count);

  /// No description provided for @monthDebtSubtitleMany.
  ///
  /// In ar, this message translates to:
  /// **'{count} حركة · مش داخلة في إجمالي المصاريف'**
  String monthDebtSubtitleMany(String count);

  /// No description provided for @monthDebtOpenDebtsButton.
  ///
  /// In ar, this message translates to:
  /// **'افتح صفحة الديون'**
  String get monthDebtOpenDebtsButton;

  /// No description provided for @firebaseInitError.
  ///
  /// In ar, this message translates to:
  /// **'في مشكلة في الاتصال بالخدمة، حاول تاني'**
  String get firebaseInitError;

  /// No description provided for @firebaseInitRetryButton.
  ///
  /// In ar, this message translates to:
  /// **'حاول تاني'**
  String get firebaseInitRetryButton;

  /// No description provided for @gamaeyaTitle.
  ///
  /// In ar, this message translates to:
  /// **'الجمعيات'**
  String get gamaeyaTitle;

  /// No description provided for @gamaeyaSettingsSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'تنظيم جمعياتك وأقساطها الشهرية'**
  String get gamaeyaSettingsSubtitle;

  /// No description provided for @gamaeyaEmptyTitle.
  ///
  /// In ar, this message translates to:
  /// **'لسه مفيش جمعيات'**
  String get gamaeyaEmptyTitle;

  /// No description provided for @gamaeyaEmptySubtitle.
  ///
  /// In ar, this message translates to:
  /// **'سجّل جمعياتك هنا عشان تتابع أقساطها وميعاد القبض بسهولة.'**
  String get gamaeyaEmptySubtitle;

  /// No description provided for @gamaeyaAddButton.
  ///
  /// In ar, this message translates to:
  /// **'إضافة جمعية'**
  String get gamaeyaAddButton;

  /// No description provided for @gamaeyaPaidProgress.
  ///
  /// In ar, this message translates to:
  /// **'دفعت {paid} من {total} قسط'**
  String gamaeyaPaidProgress(String paid, String total);

  /// No description provided for @gamaeyaRemainingInstallments.
  ///
  /// In ar, this message translates to:
  /// **'الأقساط المتبقية: {count}'**
  String gamaeyaRemainingInstallments(String count);

  /// No description provided for @gamaeyaRemainingToPay.
  ///
  /// In ar, this message translates to:
  /// **'المتبقي للدفع: {amount} جنيه'**
  String gamaeyaRemainingToPay(String amount);

  /// No description provided for @gamaeyaPayoutMonth.
  ///
  /// In ar, this message translates to:
  /// **'شهر القبض: {monthYear}'**
  String gamaeyaPayoutMonth(String monthYear);

  /// No description provided for @gamaeyaCompletedBadge.
  ///
  /// In ar, this message translates to:
  /// **'مكتملة'**
  String get gamaeyaCompletedBadge;

  /// No description provided for @gamaeyaAddTitle.
  ///
  /// In ar, this message translates to:
  /// **'جمعية جديدة'**
  String get gamaeyaAddTitle;

  /// No description provided for @gamaeyaEditTitle.
  ///
  /// In ar, this message translates to:
  /// **'تعديل الجمعية'**
  String get gamaeyaEditTitle;

  /// No description provided for @gamaeyaNameLabel.
  ///
  /// In ar, this message translates to:
  /// **'اسم الجمعية'**
  String get gamaeyaNameLabel;

  /// No description provided for @gamaeyaNameHint.
  ///
  /// In ar, this message translates to:
  /// **'مثلاً: جمعية الشغل'**
  String get gamaeyaNameHint;

  /// No description provided for @gamaeyaMonthlyAmountLabel.
  ///
  /// In ar, this message translates to:
  /// **'القسط الشهري'**
  String get gamaeyaMonthlyAmountLabel;

  /// No description provided for @gamaeyaTotalMonthsLabel.
  ///
  /// In ar, this message translates to:
  /// **'عدد الشهور'**
  String get gamaeyaTotalMonthsLabel;

  /// No description provided for @gamaeyaPayoutTurnLabel.
  ///
  /// In ar, this message translates to:
  /// **'دوري في القبض'**
  String get gamaeyaPayoutTurnLabel;

  /// No description provided for @gamaeyaStartDateLabel.
  ///
  /// In ar, this message translates to:
  /// **'تاريخ البداية'**
  String get gamaeyaStartDateLabel;

  /// No description provided for @gamaeyaPayoutAmountLabel.
  ///
  /// In ar, this message translates to:
  /// **'مبلغ القبض'**
  String get gamaeyaPayoutAmountLabel;

  /// No description provided for @gamaeyaNameRequired.
  ///
  /// In ar, this message translates to:
  /// **'برجاء إدخال اسم الجمعية'**
  String get gamaeyaNameRequired;

  /// No description provided for @gamaeyaAmountInvalid.
  ///
  /// In ar, this message translates to:
  /// **'برجاء إدخال مبلغ صحيح أكبر من الصفر'**
  String get gamaeyaAmountInvalid;

  /// No description provided for @gamaeyaMonthsInvalid.
  ///
  /// In ar, this message translates to:
  /// **'عدد الشهور يجب أن يكون 1 على الأقل'**
  String get gamaeyaMonthsInvalid;

  /// No description provided for @gamaeyaPayoutTurnInvalid.
  ///
  /// In ar, this message translates to:
  /// **'دور القبض يجب أن يكون بين 1 و {total}'**
  String gamaeyaPayoutTurnInvalid(String total);

  /// No description provided for @gamaeyaMonthsLessThanPaid.
  ///
  /// In ar, this message translates to:
  /// **'عدد الشهور أقل من الأقساط المدفوعة بالفعل'**
  String get gamaeyaMonthsLessThanPaid;

  /// No description provided for @gamaeyaSavedSuccessTitle.
  ///
  /// In ar, this message translates to:
  /// **'تم حفظ الجمعية بنجاح'**
  String get gamaeyaSavedSuccessTitle;

  /// No description provided for @gamaeyaSavedSuccessSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'تم إضافة {name} إلى قائمة الجمعيات'**
  String gamaeyaSavedSuccessSubtitle(String name);

  /// No description provided for @gamaeyaUpdatedSuccessTitle.
  ///
  /// In ar, this message translates to:
  /// **'تم تعديل الجمعية بنجاح'**
  String get gamaeyaUpdatedSuccessTitle;

  /// No description provided for @gamaeyaUpdatedSuccessSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'تم تحديث بيانات {name}'**
  String gamaeyaUpdatedSuccessSubtitle(String name);

  /// No description provided for @gamaeyaSaveError.
  ///
  /// In ar, this message translates to:
  /// **'حدث خطأ أثناء الحفظ'**
  String get gamaeyaSaveError;

  /// No description provided for @gamaeyaPayoutAmountSummary.
  ///
  /// In ar, this message translates to:
  /// **'مبلغ القبض: {amount} جنيه'**
  String gamaeyaPayoutAmountSummary(String amount);

  /// No description provided for @gamaeyaMonthsSectionTitle.
  ///
  /// In ar, this message translates to:
  /// **'الأقساط الشهرية'**
  String get gamaeyaMonthsSectionTitle;

  /// No description provided for @gamaeyaMonthTurnLabel.
  ///
  /// In ar, this message translates to:
  /// **'شهر {monthNumber} · {monthYear}'**
  String gamaeyaMonthTurnLabel(String monthNumber, String monthYear);

  /// No description provided for @gamaeyaStatusPaid.
  ///
  /// In ar, this message translates to:
  /// **'مدفوع'**
  String get gamaeyaStatusPaid;

  /// No description provided for @gamaeyaStatusUnpaid.
  ///
  /// In ar, this message translates to:
  /// **'غير مدفوع'**
  String get gamaeyaStatusUnpaid;

  /// No description provided for @gamaeyaPayoutMarker.
  ///
  /// In ar, this message translates to:
  /// **'شهر القبض'**
  String get gamaeyaPayoutMarker;

  /// No description provided for @gamaeyaPayInstallmentButton.
  ///
  /// In ar, this message translates to:
  /// **'دفعت القسط'**
  String get gamaeyaPayInstallmentButton;

  /// No description provided for @gamaeyaReceivePayoutButton.
  ///
  /// In ar, this message translates to:
  /// **'قبضت الجمعية'**
  String get gamaeyaReceivePayoutButton;

  /// No description provided for @gamaeyaPayoutReceivedBadge.
  ///
  /// In ar, this message translates to:
  /// **'تم القبض'**
  String get gamaeyaPayoutReceivedBadge;

  /// No description provided for @gamaeyaPayConfirmTitle.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد دفع القسط'**
  String get gamaeyaPayConfirmTitle;

  /// No description provided for @gamaeyaPayConfirmMessage.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل قسط شهر {monthNumber} بمبلغ {amount} جنيه؟ مش هتقدر تعدّله أو تمسحه بعد كده.'**
  String gamaeyaPayConfirmMessage(String monthNumber, String amount);

  /// No description provided for @gamaeyaPaySuccessTitle.
  ///
  /// In ar, this message translates to:
  /// **'تم تسجيل القسط بنجاح'**
  String get gamaeyaPaySuccessTitle;

  /// No description provided for @gamaeyaPaySuccessSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'تم خصم {amount} جنيه وتسجيله تحت تصنيف «جمعيات»'**
  String gamaeyaPaySuccessSubtitle(String amount);

  /// No description provided for @gamaeyaDuplicatePaymentMessage.
  ///
  /// In ar, this message translates to:
  /// **'تم دفع قسط هذا الشهر بالفعل'**
  String get gamaeyaDuplicatePaymentMessage;

  /// No description provided for @gamaeyaPayoutSuccessTitle.
  ///
  /// In ar, this message translates to:
  /// **'مبروك! تم تسجيل قبض الجمعية'**
  String get gamaeyaPayoutSuccessTitle;

  /// No description provided for @gamaeyaPayoutSuccessSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'تم إضافة {amount} جنيه إلى رصيد الشهر'**
  String gamaeyaPayoutSuccessSubtitle(String amount);

  /// No description provided for @gamaeyaPayoutAlreadyReceivedMessage.
  ///
  /// In ar, this message translates to:
  /// **'تم تسجيل قبض هذه الجمعية بالفعل'**
  String get gamaeyaPayoutAlreadyReceivedMessage;

  /// No description provided for @gamaeyaDeleteDisabledReason.
  ///
  /// In ar, this message translates to:
  /// **'لا يمكن حذف الجمعية بعد دفع قسط واحد على الأقل للحفاظ على سجل المصاريف.'**
  String get gamaeyaDeleteDisabledReason;

  /// No description provided for @gamaeyaDeleteConfirmTitle.
  ///
  /// In ar, this message translates to:
  /// **'حذف الجمعية؟'**
  String get gamaeyaDeleteConfirmTitle;

  /// No description provided for @gamaeyaDeleteConfirmMessage.
  ///
  /// In ar, this message translates to:
  /// **'هل أنت متأكد من حذف {name}؟ أي معاملات مسجلة بالفعل ستبقى كما هي.'**
  String gamaeyaDeleteConfirmMessage(String name);

  /// No description provided for @gamaeyaDeletedSuccessTitle.
  ///
  /// In ar, this message translates to:
  /// **'تم حذف الجمعية'**
  String get gamaeyaDeletedSuccessTitle;

  /// No description provided for @gamaeyaDeletedSuccessSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'تم حذف {name} بنجاح'**
  String gamaeyaDeletedSuccessSubtitle(String name);

  /// No description provided for @gamaeyaNoneAvailable.
  ///
  /// In ar, this message translates to:
  /// **'مفيش جمعيات متاحة'**
  String get gamaeyaNoneAvailable;

  /// No description provided for @gamaeyaSelectLabel.
  ///
  /// In ar, this message translates to:
  /// **'اختر الجمعية'**
  String get gamaeyaSelectLabel;

  /// No description provided for @gamaeyaSelectionRequiredError.
  ///
  /// In ar, this message translates to:
  /// **'من فضلك اختر الجمعية'**
  String get gamaeyaSelectionRequiredError;

  /// No description provided for @gamaeyaAmountMismatchError.
  ///
  /// In ar, this message translates to:
  /// **'قسط الجمعية {monthlyAmount} جنيه، ومينفعش تسجّل {enteredAmount}'**
  String gamaeyaAmountMismatchError(String monthlyAmount, String enteredAmount);

  /// No description provided for @gamaeyaLockedExpenseMessage.
  ///
  /// In ar, this message translates to:
  /// **'قسط الجمعية مقفول ومينفعش يتعدّل أو يتمسح'**
  String get gamaeyaLockedExpenseMessage;

  /// No description provided for @gamaeyaGoToGamaeyas.
  ///
  /// In ar, this message translates to:
  /// **'الذهاب إلى صفحة الجمعيات'**
  String get gamaeyaGoToGamaeyas;

  /// No description provided for @gamaeyaCannotChangeCategoryToGamaeya.
  ///
  /// In ar, this message translates to:
  /// **'مينفعش تغيّر تصنيف مصروف قديم إلى جمعيات'**
  String get gamaeyaCannotChangeCategoryToGamaeya;

  /// No description provided for @gamaeyaEndDateLabel.
  ///
  /// In ar, this message translates to:
  /// **'نهاية الجمعية'**
  String get gamaeyaEndDateLabel;

  /// No description provided for @gamaeyaEndMonthSummary.
  ///
  /// In ar, this message translates to:
  /// **'النهاية: {monthYear}'**
  String gamaeyaEndMonthSummary(String monthYear);

  /// No description provided for @gamaeyaAlreadyPaidThisMonthError.
  ///
  /// In ar, this message translates to:
  /// **'لا يمكنك دفع قسطين في نفس الشهر'**
  String get gamaeyaAlreadyPaidThisMonthError;

  /// No description provided for @gamaeyaInstallmentNotDueYetError.
  ///
  /// In ar, this message translates to:
  /// **'لا يمكنك دفع قسط شهر {monthYear} قبل ما يبدأ'**
  String gamaeyaInstallmentNotDueYetError(String monthYear);

  /// No description provided for @gamaeyaInstallmentStartsInMonth.
  ///
  /// In ar, this message translates to:
  /// **'يتفعل في شهر {monthYear}'**
  String gamaeyaInstallmentStartsInMonth(String monthYear);

  /// No description provided for @gamaeyaPayoutNotDueYetError.
  ///
  /// In ar, this message translates to:
  /// **'ميعاد قبض الجمعية لسه مجاش، هيتفعل في شهر {monthYear}'**
  String gamaeyaPayoutNotDueYetError(String monthYear);

  /// No description provided for @gamaeyaPayoutStartsInMonth.
  ///
  /// In ar, this message translates to:
  /// **'يتفعل في شهر {monthYear}'**
  String gamaeyaPayoutStartsInMonth(String monthYear);

  /// No description provided for @gamaeyaRemindTitle.
  ///
  /// In ar, this message translates to:
  /// **'ذكّرني قبل القبض'**
  String get gamaeyaRemindTitle;

  /// No description provided for @gamaeyaRemindSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'تذكير قبل ميعاد قبض الجمعية، تقدر تقفله'**
  String get gamaeyaRemindSubtitle;

  /// No description provided for @gamaeyaPayoutDateSummary.
  ///
  /// In ar, this message translates to:
  /// **'ميعاد القبض المتوقع: {date}'**
  String gamaeyaPayoutDateSummary(String date);

  /// No description provided for @gamaeyaCancelledBadge.
  ///
  /// In ar, this message translates to:
  /// **'ملغية'**
  String get gamaeyaCancelledBadge;

  /// No description provided for @gamaeyaSettledBadge.
  ///
  /// In ar, this message translates to:
  /// **'اكتملت'**
  String get gamaeyaSettledBadge;

  /// No description provided for @gamaeyaUnpaidAfterPayoutNotice.
  ///
  /// In ar, this message translates to:
  /// **'لسه عليك {count} قسط ({amount} جنيه)'**
  String gamaeyaUnpaidAfterPayoutNotice(String count, String amount);

  /// No description provided for @gamaeyaCannotCancelAfterPayoutError.
  ///
  /// In ar, this message translates to:
  /// **'مينفعش تلغي الجمعية بعد ما قبضتها ولسه عليك أقساط'**
  String get gamaeyaCannotCancelAfterPayoutError;

  /// No description provided for @gamaeyaPayoutConfirmTitle.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد قبض الجمعية'**
  String get gamaeyaPayoutConfirmTitle;

  /// No description provided for @gamaeyaPayoutConfirmMessage.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد استلام قبض الجمعية بمبلغ {amount} جنيه عن شهر {monthYear}؟ هيتم إضافته لدخل الشهر ده ومش هتقدر تعدّله أو تمسحه.'**
  String gamaeyaPayoutConfirmMessage(String amount, String monthYear);

  /// No description provided for @gamaeyaPayoutConfirmButton.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد القبض'**
  String get gamaeyaPayoutConfirmButton;

  /// No description provided for @gamaeyaPayoutNotYetButton.
  ///
  /// In ar, this message translates to:
  /// **'لسه'**
  String get gamaeyaPayoutNotYetButton;

  /// No description provided for @gamaeyaCancelButton.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء الجمعية'**
  String get gamaeyaCancelButton;

  /// No description provided for @gamaeyaCancelConfirmTitle.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء الجمعية؟'**
  String get gamaeyaCancelConfirmTitle;

  /// No description provided for @gamaeyaCancelConfirmMessage.
  ///
  /// In ar, this message translates to:
  /// **'لو ألغيت الجمعية، الأقساط الجاية هتتوقف، وكل اللي اتدفع أو اتقبض بالفعل هيفضل زي ما هو. الإلغاء نهائي ومش هتقدر ترجّعها تاني.'**
  String get gamaeyaCancelConfirmMessage;

  /// No description provided for @gamaeyaCancelConfirmAction.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد الإلغاء'**
  String get gamaeyaCancelConfirmAction;

  /// No description provided for @gamaeyaCancelBackAction.
  ///
  /// In ar, this message translates to:
  /// **'تراجع'**
  String get gamaeyaCancelBackAction;

  /// No description provided for @gamaeyaCancelledSuccessTitle.
  ///
  /// In ar, this message translates to:
  /// **'تم إلغاء الجمعية'**
  String get gamaeyaCancelledSuccessTitle;

  /// No description provided for @gamaeyaCancelledSuccessSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'تم إلغاء {name} مع الحفاظ على كل المعاملات المسجلة'**
  String gamaeyaCancelledSuccessSubtitle(String name);

  /// No description provided for @signInLoading.
  ///
  /// In ar, this message translates to:
  /// **'جاري تسجيل الدخول...'**
  String get signInLoading;

  /// No description provided for @signInLoadingSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'جاري الاتصال وتجهيز حسابك...'**
  String get signInLoadingSubtitle;

  /// No description provided for @insufficientBalanceTitle.
  ///
  /// In ar, this message translates to:
  /// **'المبلغ أكبر من الإجمالي المتوفر'**
  String get insufficientBalanceTitle;

  /// No description provided for @insufficientBalanceMessage.
  ///
  /// In ar, this message translates to:
  /// **'مينفعش تخصم {requested} جنيه لأن الإجمالي المتوفر معاك حالياً {available} جنيه بس.'**
  String insufficientBalanceMessage(String requested, String available);

  /// No description provided for @insufficientBalanceZeroMessage.
  ///
  /// In ar, this message translates to:
  /// **'مينفعش تخصم {requested} جنيه لأن الإجمالي المتوفر معاك حالياً 0 جنيه. ضيف ميزانية أو دخل الأول.'**
  String insufficientBalanceZeroMessage(String requested);

  /// No description provided for @insufficientBalanceGamaeyaMessage.
  ///
  /// In ar, this message translates to:
  /// **'مينفعش تسدد قسط الجمعية ({requested} جنيه) لأن الإجمالي المتوفر معاك حالياً {available} جنيه بس.'**
  String insufficientBalanceGamaeyaMessage(String requested, String available);

  /// No description provided for @okGotIt.
  ///
  /// In ar, this message translates to:
  /// **'تمام، فهمت'**
  String get okGotIt;

  /// No description provided for @forgotPinButton.
  ///
  /// In ar, this message translates to:
  /// **'نسيت رمز المرور؟'**
  String get forgotPinButton;

  /// No description provided for @forgotPinVerifying.
  ///
  /// In ar, this message translates to:
  /// **'جاري التحقق...'**
  String get forgotPinVerifying;

  /// No description provided for @forgotPinTitle.
  ///
  /// In ar, this message translates to:
  /// **'إعادة تعيين رمز المرور'**
  String get forgotPinTitle;

  /// No description provided for @forgotPinConfirmMessage.
  ///
  /// In ar, this message translates to:
  /// **'لتعيين رمز مرور جديد، يلزم التحقق من هويتك عبر نفس حساب جوجل المسجل حالياً على الجهاز:'**
  String get forgotPinConfirmMessage;

  /// No description provided for @forgotPinConfirmNote.
  ///
  /// In ar, this message translates to:
  /// **'بعد التحقق بنجاح ستتمكن من اختيار رمز مرور جديد على جهازك مباشرة.'**
  String get forgotPinConfirmNote;

  /// No description provided for @forgotPinVerifyAction.
  ///
  /// In ar, this message translates to:
  /// **'التحقق عبر جوجل'**
  String get forgotPinVerifyAction;

  /// No description provided for @forgotPinNotSignedInMessage.
  ///
  /// In ar, this message translates to:
  /// **'لا يمكن إعادة تعيين رمز المرور بدون تسجيل الدخول بحساب جوجل المرتبط بالتطبيق.'**
  String get forgotPinNotSignedInMessage;

  /// No description provided for @forgotPinSignInAction.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل الدخول'**
  String get forgotPinSignInAction;

  /// No description provided for @forgotPinCancelledError.
  ///
  /// In ar, this message translates to:
  /// **'تم إلغاء التحقق. لم يتم تغيير رمز المرور.'**
  String get forgotPinCancelledError;

  /// No description provided for @forgotPinAccountMismatchError.
  ///
  /// In ar, this message translates to:
  /// **'الحساب المختار مختلف عن الحساب المسجل حالياً. يُرجى اختيار نفس حساب جوجل.'**
  String get forgotPinAccountMismatchError;

  /// No description provided for @forgotPinFailedError.
  ///
  /// In ar, this message translates to:
  /// **'تعذر التحقق من حساب جوجل. يُرجى التحقق من الإنترنت والمحاولة مرة أخرى.'**
  String get forgotPinFailedError;

  /// No description provided for @forgotPinErrorTitle.
  ///
  /// In ar, this message translates to:
  /// **'تعذر التحقق من الحساب'**
  String get forgotPinErrorTitle;

  /// No description provided for @resetPinEnterNewTitle.
  ///
  /// In ar, this message translates to:
  /// **'أدخل رمز المرور الجديد'**
  String get resetPinEnterNewTitle;

  /// No description provided for @resetPinConfirmNewTitle.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد رمز المرور الجديد'**
  String get resetPinConfirmNewTitle;

  /// No description provided for @resetPinEnterNewSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'اختر رمزاً مكوّناً من 4 أرقام لفتح التطبيق'**
  String get resetPinEnterNewSubtitle;

  /// No description provided for @resetPinConfirmNewSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'أعد كتابة الرمز نفسه للتأكيد'**
  String get resetPinConfirmNewSubtitle;

  /// No description provided for @resetPinMismatchError.
  ///
  /// In ar, this message translates to:
  /// **'الرمز غير متطابق، حاول مرة أخرى'**
  String get resetPinMismatchError;

  /// No description provided for @forgotPinOk.
  ///
  /// In ar, this message translates to:
  /// **'حسناً'**
  String get forgotPinOk;

  /// No description provided for @deleteAccountTitle.
  ///
  /// In ar, this message translates to:
  /// **'حذف الحساب وكل بياناتي'**
  String get deleteAccountTitle;

  /// No description provided for @deleteAccountSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'مسح الحساب والنسخة الاحتياطية وكل البيانات نهائياً'**
  String get deleteAccountSubtitle;

  /// No description provided for @deleteAccountDialogTitle.
  ///
  /// In ar, this message translates to:
  /// **'حذف الحساب نهائياً؟'**
  String get deleteAccountDialogTitle;

  /// No description provided for @deleteAccountDialogBody.
  ///
  /// In ar, this message translates to:
  /// **'لما تحذف حسابك، هيتم مسح الحاجات دي نهائياً:\n• النسخة الاحتياطية على السحابة\n• ربط حساب جوجل بالتطبيق\n• كل البيانات على الموبايل (المصاريف، الدخل، الديون، الأهداف، الجمعية، الاشتراكات، الإعدادات، ورمز المرور PIN)\n\nالإجراء ده نهائي ومش هينفع ترجع فيه.'**
  String get deleteAccountDialogBody;

  /// No description provided for @deleteAccountTypeHint.
  ///
  /// In ar, this message translates to:
  /// **'اكتب كلمة \"حذف\" للتأكيد'**
  String get deleteAccountTypeHint;

  /// No description provided for @deleteAccountConfirmButton.
  ///
  /// In ar, this message translates to:
  /// **'حذف الحساب نهائياً'**
  String get deleteAccountConfirmButton;

  /// No description provided for @deleteAccountProgress.
  ///
  /// In ar, this message translates to:
  /// **'جاري حذف الحساب وكل البيانات...'**
  String get deleteAccountProgress;

  /// No description provided for @deleteAccountOfflineError.
  ///
  /// In ar, this message translates to:
  /// **'محتاج إنترنت علشان تحذف الحساب'**
  String get deleteAccountOfflineError;

  /// No description provided for @deleteAccountReauthCancelled.
  ///
  /// In ar, this message translates to:
  /// **'تم إلغاء التحقق. لم يتم حذف الحساب.'**
  String get deleteAccountReauthCancelled;

  /// No description provided for @deleteAccountReauthMismatch.
  ///
  /// In ar, this message translates to:
  /// **'الحساب المختار مختلف عن الحساب المسجل حالياً. يُرجى اختيار نفس حساب جوجل.'**
  String get deleteAccountReauthMismatch;

  /// No description provided for @deleteAccountReauthFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذر التحقق من حساب جوجل. لم يتم حذف الحساب.'**
  String get deleteAccountReauthFailed;

  /// No description provided for @deleteAccountBackupFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذر حذف النسخة الاحتياطية من السحابة. تقدر تحاول تاني.'**
  String get deleteAccountBackupFailed;

  /// No description provided for @deleteAccountAuthFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذر حذف الحساب. تأكد من الإنترنت وحاول تاني.'**
  String get deleteAccountAuthFailed;

  /// No description provided for @deleteAccountSuccess.
  ///
  /// In ar, this message translates to:
  /// **'تم حذف حسابك وكل بياناتك بنجاح'**
  String get deleteAccountSuccess;

  /// No description provided for @gamaeyaEditTooltip.
  ///
  /// In ar, this message translates to:
  /// **'تعديل الجمعية'**
  String get gamaeyaEditTooltip;

  /// No description provided for @gamaeyaPaidFieldsLockedNote.
  ///
  /// In ar, this message translates to:
  /// **'اتقفلوا بعد ما دفعت أول قسط علشان حساباتك ماتتلخبطش.'**
  String get gamaeyaPaidFieldsLockedNote;

  /// No description provided for @gamaeyaPayoutReceivedTurnLockedNote.
  ///
  /// In ar, this message translates to:
  /// **'القبض اتسجّل كدخل فعلي، فمينفعش تغيّر دوره.'**
  String get gamaeyaPayoutReceivedTurnLockedNote;

  /// No description provided for @voiceServiceBusyError.
  ///
  /// In ar, this message translates to:
  /// **'الخدمة مشغولة دلوقتي. جرّب بعد شوية، أو سجّل يدوي.'**
  String get voiceServiceBusyError;

  /// No description provided for @voiceRemainingFifteenSeconds.
  ///
  /// In ar, this message translates to:
  /// **'باقي 15 ثانية'**
  String get voiceRemainingFifteenSeconds;

  /// No description provided for @voiceStoppedAtTwoMinutes.
  ///
  /// In ar, this message translates to:
  /// **'وقفنا التسجيل عند دقيقتين'**
  String get voiceStoppedAtTwoMinutes;

  /// No description provided for @voiceDailyLimitReached.
  ///
  /// In ar, this message translates to:
  /// **'خلّصت تسجيلاتك الصوتية النهارده 🎙️ تقدر تسجّل يدوي دلوقتي، والصوت بيرجع بكره.'**
  String get voiceDailyLimitReached;

  /// No description provided for @voiceAddManuallyButton.
  ///
  /// In ar, this message translates to:
  /// **'سجّل يدوي'**
  String get voiceAddManuallyButton;

  /// No description provided for @voiceOkButton.
  ///
  /// In ar, this message translates to:
  /// **'موافق'**
  String get voiceOkButton;

  /// No description provided for @voiceRemainingTwoHint.
  ///
  /// In ar, this message translates to:
  /// **'باقيلك 2 تسجيل صوتي النهارده'**
  String get voiceRemainingTwoHint;

  /// No description provided for @voiceRemainingOneHint.
  ///
  /// In ar, this message translates to:
  /// **'باقيلك تسجيل صوتي واحد النهارده'**
  String get voiceRemainingOneHint;

  /// No description provided for @aboutAppTitle.
  ///
  /// In ar, this message translates to:
  /// **'عن التطبيق'**
  String get aboutAppTitle;

  /// No description provided for @aboutDeveloperCredit.
  ///
  /// In ar, this message translates to:
  /// **'تطوير: محمد إبراهيم عبد الغني'**
  String get aboutDeveloperCredit;

  /// No description provided for @aboutSupportEmailLabel.
  ///
  /// In ar, this message translates to:
  /// **'تواصل مع الدعم'**
  String get aboutSupportEmailLabel;

  /// No description provided for @aboutPrivacyPolicy.
  ///
  /// In ar, this message translates to:
  /// **'سياسة الخصوصية'**
  String get aboutPrivacyPolicy;

  /// No description provided for @aboutDeleteAccountData.
  ///
  /// In ar, this message translates to:
  /// **'حذف الحساب والبيانات'**
  String get aboutDeleteAccountData;

  /// No description provided for @aboutOpenLinkError.
  ///
  /// In ar, this message translates to:
  /// **'تعذر فتح الرابط'**
  String get aboutOpenLinkError;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
