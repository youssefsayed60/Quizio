import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/di/service_locator.dart';
import 'core/navigation/app_router.dart';
import 'core/state/app_settings_cubit.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'core/utils/notifications/FCM_service.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await EasyLocalization.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  await FCMServices.initializeServiceAccount();
  await FCMServices.initializeMessaging();

  await FirebaseAppCheck.instance.activate(
    providerAndroid: kDebugMode ? AndroidDebugProvider() : AndroidPlayIntegrityProvider(),
  );

  await Supabase.initialize(
    url: 'https://grvmaivyfagahrkstjcz.supabase.co',
    anonKey: 'sb_publishable_vZXtIFGStbzdwecPkjvL-Q_t3i96pu8',
  );

  await setupServiceLocator();
  await getIt<AppSettingsCubit>().load();

  runApp(
    EasyLocalization(
      supportedLocales: const [
        Locale('en'),
        Locale('ar'),
      ],
      path: 'assets/lang',
      fallbackLocale: const Locale('en'),
      useFallbackTranslations: true,
      child: BlocProvider<AppSettingsCubit>.value(
        value: getIt<AppSettingsCubit>(),
        child: const MyApp(),
      ),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(393, 852),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) {
        return BlocBuilder<AppSettingsCubit, AppSettingsState>(
          builder: (context, settings) {
            final languageCode = context.locale.languageCode;
            final isDark = settings.isDark;
            final isArabic = languageCode == 'ar';

            return MaterialApp(
              navigatorKey: AppRouter.navigatorKey,
              title: 'Quizio',
              debugShowCheckedModeBanner: false,
              theme: AppTheme.build(
                brightness: Brightness.light,
                languageCode: languageCode,
              ),
              darkTheme: AppTheme.build(
                brightness: Brightness.dark,
                languageCode: languageCode,
              ),
              themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
              locale: context.locale,
              supportedLocales: context.supportedLocales,
              localizationsDelegates: context.localizationDelegates,
              initialRoute: AppRoutes.splash,
              onGenerateRoute: AppRouter.onGenerateRoute,
              builder: (context, navigatorChild) {
                // Keep AppColors in sync with the *resolved* brightness so
                // hardcoded color usages follow the active theme.
                AppColors.isDark =
                    Theme.of(context).brightness == Brightness.dark;

                Widget result = navigatorChild ?? const SizedBox.shrink();

                // Force a full subtree rebuild on theme change so widgets
                // reading AppColors getters directly pick up the new palette.
                result = KeyedSubtree(
                  key: ValueKey(
                    'theme_${Theme.of(context).brightness}',
                  ),
                  child: result,
                );

                // Arabic glyphs read smaller — give them a slight scale boost.
                if (isArabic) {
                  result = MediaQuery(
                    data: MediaQuery.of(context).copyWith(
                          textScaler: const TextScaler.linear(1.05),
                        ),
                    child: result,
                  );
                }

                return result;
              },
            );
          },
        );
      },
    );
  }
}
