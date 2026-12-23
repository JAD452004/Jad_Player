import 'package:flutter/material.dart';

import '../core/constants/app_constants.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_text_styles.dart';

class BrandHeader extends StatelessWidget {
  final VoidCallback? onSearchTap;
  final VoidCallback? onSettingsTap;
  final bool showActions;
  final bool showSearchAction;

  const BrandHeader({
    super.key,
    this.onSearchTap,
    this.onSettingsTap,
    this.showActions = true,
    this.showSearchAction = true,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
          ),
          clipBehavior: Clip.antiAlias,
          child: Image.asset(
            'assets/images/logo_symbol.png',
            fit: BoxFit.contain,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              RichText(
                text: const TextSpan(
                  children: [
                    TextSpan(text: 'JAD ', style: AppTextStyles.brandTitle),
                    TextSpan(text: 'Player', style: AppTextStyles.brandAccent),
                  ],
                ),
              ),
              const SizedBox(height: 2),
              Text(
                AppConstants.appSloganFr,
                style: context.appBrandSubtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        if (showActions) ...[
          if (showSearchAction)
            IconButton(
              onPressed: onSearchTap,
              icon: Icon(Icons.search, color: context.appTextPrimary),
              tooltip: 'Rechercher',
            ),
          IconButton(
            onPressed: onSettingsTap,
            icon: Icon(Icons.settings_outlined, color: context.appTextPrimary),
            tooltip: 'Paramètres',
          ),
        ],
      ],
    );
  }
}
