// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Baqy';

  @override
  String get appNameSub => 'BAQY';

  @override
  String get tabHome => 'Home';

  @override
  String get tabGoals => 'Goals';

  @override
  String get tabAppointments => 'Appointments';

  @override
  String get tabDebts => 'Debts';

  @override
  String get signInTitle => 'Welcome to Baqy';

  @override
  String get signInSubtitle =>
      'Sign in and track your expenses with your voice';

  @override
  String get signInWithGoogle => 'Sign in with Google';

  @override
  String get signInError => 'Couldn\'t sign you in, try again';

  @override
  String get privacyLine =>
      'Your data is securely saved and linked to your Gmail account for protection, and no one saves your voice or speech.';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get languageLabel => 'Language';

  @override
  String get langArabic => 'عربي';

  @override
  String get langEnglish => 'English';

  @override
  String get budgetForMonth => 'Budget for';

  @override
  String get edit => 'Edit';

  @override
  String get privacyTitle => 'Your Privacy';

  @override
  String get privacyDescription =>
      'Your data and expenses are securely saved and linked to your Gmail account for protection so you can restore them anytime if you change devices, and no one else can access your data.';

  @override
  String get backupCardTitle => 'Cloud Backup';

  @override
  String backupLastBackup(String dateTime) {
    return 'Last backup: $dateTime';
  }

  @override
  String get backupNoBackupYet => 'No backup yet';

  @override
  String get backupSaveNow => 'Back up now';

  @override
  String get backupRestore => 'Restore';

  @override
  String get backupSavedSuccess => 'Backup saved successfully';

  @override
  String get backupSaveFailed => 'Couldn\'t save backup, try again';

  @override
  String get backupRestoreSuccess => 'Data restored successfully';

  @override
  String get backupRestoreFailed => 'Couldn\'t restore data, try again';

  @override
  String get backupNotFound => 'No saved backup found';

  @override
  String get backupNewerVersionError =>
      'This backup is from a newer version, update the app';

  @override
  String get backupFoundDialogTitle => 'Backup Found';

  @override
  String backupFoundDialogBody(String dateTime) {
    return 'We found saved data on your account (last updated $dateTime). Would you like to restore it?';
  }

  @override
  String get backupStartFresh => 'Start Fresh';

  @override
  String get backupConfirmStartFreshTitle => 'Are you sure?';

  @override
  String get backupConfirmStartFreshBody =>
      'The old backup will be replaced when the app saves a new backup.';

  @override
  String get backupBack => 'Back';

  @override
  String get backupRestoringProgress => 'Restoring your data...';

  @override
  String get backupManualRestoreTitle => 'Restore Backup?';

  @override
  String get backupManualRestoreBody =>
      'The data on this phone will be replaced with the latest backup saved on your account.';

  @override
  String get dbKeyErrorDialogTitle => 'Unable to open your data on this device';

  @override
  String get dbKeyErrorDialogBody =>
      'If you have a backup on your account you can restore it. Your old data on this device will not be deleted.';

  @override
  String get dbKeyErrorRestoreButton => 'Restore from backup';

  @override
  String get dbKeyErrorLaterButton => 'Later';

  @override
  String get dbKeyErrorRestoreFailed =>
      'Couldn\'t restore your data right now. Check your connection and try again.';

  @override
  String get dbKeyErrorRetryButton => 'Try again';

  @override
  String get dbKeyErrorBackToSignInButton => 'Back to sign in';

  @override
  String get feedbackTitle => 'Send Us Feedback';

  @override
  String get feedbackDescription =>
      'Have an idea or an issue? Send it to help us improve the app.';

  @override
  String get gmail => 'Gmail';

  @override
  String get whatsapp => 'WhatsApp';

  @override
  String get signOut => 'Sign Out';

  @override
  String get madeBy => 'Made by Mohamed Ibrahim';

  @override
  String get currencyEgp => 'EGP';

  @override
  String get goodMorning => 'Good morning';

  @override
  String get goodEvening => 'Good evening';

  @override
  String get save => 'Save';

  @override
  String get cancel => 'Cancel';

  @override
  String get delete => 'Delete';

  @override
  String get confirm => 'Confirm';

  @override
  String get addExpense => 'Add Expense';

  @override
  String get recentExpenses => 'Recent Expenses';

  @override
  String get remaining => 'Remaining';

  @override
  String get spent => 'Spent';

  @override
  String get totalBudget => 'Budget';

  @override
  String get savings => 'Savings';

  @override
  String get debt => 'Debts';

  @override
  String get monthJan => 'January';

  @override
  String get monthFeb => 'February';

  @override
  String get monthMar => 'March';

  @override
  String get monthApr => 'April';

  @override
  String get monthMay => 'May';

  @override
  String get monthJun => 'June';

  @override
  String get monthJul => 'July';

  @override
  String get monthAug => 'August';

  @override
  String get monthSep => 'September';

  @override
  String get monthOct => 'October';

  @override
  String get monthNov => 'November';

  @override
  String get monthDec => 'December';

  @override
  String get backupDataUpdatedSnackbar => 'Your data has been updated';

  @override
  String get backupConflictDialogTitle => 'Data Conflict';

  @override
  String get backupConflictDialogBody =>
      'There are unsaved edits on this device, and a newer version exists on your account. What would you like to keep?';

  @override
  String get backupConflictKeepLocal => 'Keep device version';

  @override
  String get backupConflictKeepCloud => 'Keep account version';

  @override
  String get refreshOffline =>
      'No connection, showing data stored on this device';

  @override
  String get refreshFailed => 'Couldn\'t refresh, try again';

  @override
  String get exportPdfTooltip => 'Export as PDF';

  @override
  String get exportPdfSemantics => 'Export month details as PDF';

  @override
  String get exportExcelTooltip => 'Export as Excel';

  @override
  String get exportExcelSemantics => 'Export month details as Excel';

  @override
  String get exportNoOperationsSnackbar => 'No operations in this month';

  @override
  String get exportFailedSnackbar => 'Couldn\'t prepare the file, try again';

  @override
  String get exportSummaryTitle => 'Month Summary';

  @override
  String get exportTotalExpenses => 'Total Expenses';

  @override
  String get exportTotalIncome => 'Total Income';

  @override
  String get exportMonthBudget => 'Month Budget';

  @override
  String get exportRemainingAmount => 'Remaining Amount';

  @override
  String get exportOperationsCount => 'Operations Count';

  @override
  String get exportCreatedAt => 'Created At';

  @override
  String get exportSheetSummary => 'Summary';

  @override
  String get exportSheetOperations => 'Operations';

  @override
  String get exportChartCategoryExpenses => 'Expenses by Category';

  @override
  String get exportChartDailyExpenses => 'Daily Expenses';

  @override
  String get exportChartCategoryPercentage => 'Category Percentage Share';

  @override
  String get exportColCategory => 'Category';

  @override
  String get exportColOperationsCount => 'Operations';

  @override
  String get exportColTotal => 'Total';

  @override
  String get exportColPercentage => 'Percentage';

  @override
  String get exportColDate => 'Date';

  @override
  String get exportColDay => 'Day';

  @override
  String get exportColTime => 'Time';

  @override
  String get exportColDescription => 'Description / Note';

  @override
  String get exportColType => 'Type';

  @override
  String get exportColAmount => 'Amount';

  @override
  String get exportTypeExpense => 'Expense';

  @override
  String get exportTypeIncome => 'Income';

  @override
  String get exportTypeSaving => 'Saving';

  @override
  String exportPageOf(String current, String total) {
    return 'Page $current of $total';
  }

  @override
  String get daySaturday => 'Saturday';

  @override
  String get daySunday => 'Sunday';

  @override
  String get dayMonday => 'Monday';

  @override
  String get dayTuesday => 'Tuesday';

  @override
  String get dayWednesday => 'Wednesday';

  @override
  String get dayThursday => 'Thursday';

  @override
  String get dayFriday => 'Friday';

  @override
  String get exportDownloadButton => 'Download to Phone';

  @override
  String get exportShareButton => 'Share File';

  @override
  String get exportSavedSuccess => 'File saved to Downloads folder';

  @override
  String get exportVisualChart => 'Visual Distribution';

  @override
  String get exportTotalLabel => 'Grand Total';

  @override
  String shortcutExpenseRecordedSingle(String amount, String category) {
    return 'Recorded $amount EGP in $category';
  }

  @override
  String shortcutExpenseRecordedMultiple(int count, String amount) {
    return 'Recorded $count expenses totaling $amount EGP';
  }

  @override
  String get undo => 'Undo';

  @override
  String get shortcutVoiceRecord => 'Voice Record';

  @override
  String get voiceConnectionError => 'Connection failed, try again';

  @override
  String get retry => 'Retry';

  @override
  String get debtLabel => 'Debt';

  @override
  String debtMovementLent(String personName) {
    return 'Lent $personName';
  }

  @override
  String debtMovementBorrowed(String personName) {
    return 'Borrowed from $personName';
  }

  @override
  String debtMovementRepaid(String personName) {
    return 'Repaid $personName';
  }

  @override
  String debtMovementReceived(String personName) {
    return '$personName repaid you';
  }

  @override
  String get debtLockedMessage =>
      'This transaction is recorded as a debt, go to the debts page to manage it';

  @override
  String get debtMovementCardTitle => 'Debt Movements';

  @override
  String get debtSummaryLent => 'Lent';

  @override
  String get debtSummaryBorrowed => 'Borrowed';

  @override
  String get debtSummaryRepaid => 'Repaid';

  @override
  String get debtSummaryReceivedBack => 'Received back';

  @override
  String get debtSummaryNet => 'Net';

  @override
  String get monthMoneySummaryTitle => 'Your Money This Month';

  @override
  String get expectedIncomeSwitchSubscriptions => 'Subscriptions';

  @override
  String get expectedIncomeSwitchExpectedIncome => 'Expected Income';

  @override
  String expectedIncomeYearExpectedTitle(String year) {
    return 'Expected in $year';
  }

  @override
  String expectedIncomeSourcesCount(String count) {
    return '$count sources';
  }

  @override
  String get expectedIncomeSourcesCountOne => '1 source';

  @override
  String get expectedIncomePlanningNote =>
      'For planning only. Remaining won\'t change until you tap \"Received\".';

  @override
  String get expectedIncomeComingSoon => 'Coming Soon';

  @override
  String get expectedIncomeReceivedButton => 'Received';

  @override
  String get expectedIncomeAddButton => '+ Add Expected Income';

  @override
  String get expectedIncomeNewTitle => 'New Expected Income';

  @override
  String get expectedIncomeEditTitle => 'Edit Expected Income';

  @override
  String get expectedIncomeNameLabel => 'Name';

  @override
  String get expectedIncomeNameHint => 'e.g. Apartment rent';

  @override
  String get expectedIncomeAmountLabel => 'Amount';

  @override
  String get expectedIncomeFrequencyLabel => 'Repeats every';

  @override
  String get expectedIncomeFreqMonthly => 'Monthly';

  @override
  String get expectedIncomeFreqQuarterly => 'Every 3 months';

  @override
  String get expectedIncomeFreqSemiannual => 'Every 6 months';

  @override
  String get expectedIncomeFreqYearly => 'Yearly';

  @override
  String get expectedIncomeFreqOnce => 'Once';

  @override
  String get expectedIncomeFirstDueLabel => 'First due date';

  @override
  String get expectedIncomeRemindMe => 'Remind me';

  @override
  String get expectedIncomeRemindOptional => 'Optional, you can turn it off';

  @override
  String get expectedIncomeOffsetOnDay => 'On due day';

  @override
  String get expectedIncomeOffsetOneDay => '1 day before';

  @override
  String get expectedIncomeOffsetThreeDays => '3 days before';

  @override
  String get expectedIncomeMenuEdit => 'Edit';

  @override
  String get expectedIncomeMenuSkip => 'Skip this time';

  @override
  String get expectedIncomeMenuDelete => 'Delete';

  @override
  String get expectedIncomeOverdueOneDay => '1 day overdue';

  @override
  String get expectedIncomeOverdueTwoDays => '2 days overdue';

  @override
  String expectedIncomeOverdueFewDays(String days) {
    return '$days days overdue';
  }

  @override
  String expectedIncomeOverdueManyDays(String days) {
    return '$days days overdue';
  }

  @override
  String get expectedIncomeDueToday => 'Today';

  @override
  String get expectedIncomeDueTomorrow => 'Tomorrow';

  @override
  String expectedIncomeDueInDays(String days) {
    return 'In $days days';
  }

  @override
  String get expectedIncomeReceiveDateLabel => 'Received date';

  @override
  String expectedIncomeRemainingPreview(String fromAmount, String toAmount) {
    return 'Remaining will go from $fromAmount to $toAmount';
  }

  @override
  String get expectedIncomeConfirmReceive => 'Confirm Receipt';

  @override
  String get expectedIncomeNotYet => 'Not yet';

  @override
  String get expectedIncomeEmptyTitle => 'Plan your expected income';

  @override
  String get expectedIncomeEmptySubtitle =>
      'Track upcoming rents or payments across the year without affecting your remaining balance until received.';

  @override
  String get expectedIncomeDeleteTitle => 'Delete expected income?';

  @override
  String get expectedIncomeDeleteMessage =>
      'Only future occurrences will be removed. Any income already recorded will remain untouched.';

  @override
  String get expectedIncomeLockedMessage =>
      'This transaction comes from Expected Income. Go to Appointments to manage it.';

  @override
  String get expectedIncomeGoToAppointments => 'Go to Appointments';

  @override
  String get expectedIncomeReceivedSectionTitle => 'Received';

  @override
  String get expectedIncomeArchiveSectionTitle => 'Year Archive';

  @override
  String get expectedIncomeSkippedBadge => 'Skipped';

  @override
  String expectedIncomeReceivedSuccess(String name) {
    return 'Recorded receipt for $name';
  }

  @override
  String get expectedIncomeNameRequired => 'Please enter a name';

  @override
  String get expectedIncomeAmountRequired => 'Please enter a valid amount';

  @override
  String expectedIncomeComingInMonth(String monthName) {
    return 'Coming in $monthName';
  }

  @override
  String get exportCategoryIncome => 'Income';

  @override
  String get exportColPersonName => 'Name';

  @override
  String get exportDebtExcludedNote => 'Not included in expenses';

  @override
  String get exportDebtNoticeTitle =>
      'Notice: Debt Movements Section Only (Owed & Owe)';

  @override
  String get exportDebtNoticeBody =>
      'This section shows money you lent, borrowed, repaid, or received back only, and is excluded from monthly expenses.';

  @override
  String get monthDebtSubtitleOne =>
      '1 movement · Not included in total expenses';

  @override
  String get monthDebtSubtitleTwo =>
      '2 movements · Not included in total expenses';

  @override
  String monthDebtSubtitleFew(String count) {
    return '$count movements · Not included in total expenses';
  }

  @override
  String monthDebtSubtitleMany(String count) {
    return '$count movements · Not included in total expenses';
  }

  @override
  String get monthDebtOpenDebtsButton => 'Open Debts Page';

  @override
  String get firebaseInitError =>
      'There was a problem connecting to the service, try again';

  @override
  String get firebaseInitRetryButton => 'Try again';
}
