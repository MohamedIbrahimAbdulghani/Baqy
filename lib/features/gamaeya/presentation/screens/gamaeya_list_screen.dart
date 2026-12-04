import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../widgets/gamaeya_view.dart';

class GamaeyaListScreen extends StatelessWidget {
  const GamaeyaListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        title: Text(
          l10n?.gamaeyaTitle ?? 'الجمعيات',
          style: TextStyle(
            fontFamily: AppTheme.fontFamily,
            fontSize: 22.0,
            fontWeight: FontWeight.bold,
            color: AppColors.text,
          ),
        ),
        leading: IconButton(
          icon: Icon(
            isArabic
                ? Icons.arrow_forward_ios_rounded
                : Icons.arrow_back_ios_rounded,
            size: 20.0,
            color: AppColors.text,
          ),
          onPressed: () => context.pop(),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push('/add-gamaeya'),
        backgroundColor: AppColors.mainGreen,
        foregroundColor: Colors.white,
        elevation: 3.0,
        child: const Icon(Icons.add_rounded, size: 28.0),
      ),
      body: const SafeArea(child: GamaeyaView()),
    );
  }
}
