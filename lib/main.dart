// ignore_for_file: unused_element

import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:homewalkers_app/core/utils/internet_connection_utils.dart';
import 'package:homewalkers_app/data/data_sources/get_all_sales_api_service.dart';
import 'package:homewalkers_app/data/data_sources/get_all_users_api_service.dart';
import 'package:homewalkers_app/data/data_sources/get_all_users_for_signup_api_service.dart';
import 'package:homewalkers_app/data/data_sources/leads_api_service.dart';
import 'package:homewalkers_app/data/data_sources/stages_api_service.dart';
import 'package:homewalkers_app/presentation/screens/AI/ai_chat_overlay.dart';
import 'package:homewalkers_app/presentation/screens/decider_screen.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:homewalkers_app/presentation/screens/splash_screen.dart';
import 'package:homewalkers_app/presentation/viewModels/Manager/cubit/get_manager_leads_cubit.dart';
import 'package:homewalkers_app/presentation/viewModels/Marketer/leads/cubit/get_leads_marketer_cubit.dart';
import 'package:homewalkers_app/presentation/viewModels/get_all_users/cubit/get_all_users_cubit.dart';
import 'package:homewalkers_app/presentation/viewModels/get_all_users_signup/cubit/getalluserssignup_cubit.dart';
import 'package:homewalkers_app/presentation/screens/Admin/update_service.dart';
import 'package:homewalkers_app/presentation/viewModels/sales/get_all_sales/get_all_sales_cubit.dart';
import 'package:homewalkers_app/presentation/viewModels/sales/get_leads_sales/get_leads_cubit.dart';
import 'package:homewalkers_app/presentation/viewModels/sales/notifications/notification_helper.dart';
import 'package:homewalkers_app/presentation/viewModels/sales/notifications/notifications_cubit.dart';
import 'package:homewalkers_app/presentation/viewModels/sales/stages/stages_cubit.dart';
import 'package:homewalkers_app/presentation/viewModels/sales/theme/theme_cubit.dart';
import 'package:homewalkers_app/presentation/viewModels/team_leader/cubit/get_leads_team_leader_cubit.dart';
import 'package:phone_state/phone_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  log("[Background] Message: ${message.messageId}");
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp();

    await FirebaseMessaging.instance
        .setForegroundNotificationPresentationOptions(
          alert: true,
          badge: true,
          sound: true,
        );
    debugPrint("✅ Firebase initialized. Active apps: ${Firebase.apps.length}");

    // Check if app is actually configured
    if (Firebase.apps.isEmpty) {
      debugPrint("⚠️ No Firebase apps configured after initializeApp()");
    }

    // Initialize Remote Config for app updates (non-blocking)
    UpdateService.initRemoteConfig().catchError((e) {
      debugPrint("⚠️ Remote Config init error: $e");
    });
  } catch (e) {
    debugPrint("❌ Firebase initialization or token retrieval failed: $e");
  }

  // Small delay to ensure native side is ready
  await Future.delayed(const Duration(seconds: 1));

  // تهيئة الثيم
  final prefs = await SharedPreferences.getInstance();
  final isDark = prefs.getBool('isDarkMode') ?? false;
  final initialTheme = isDark ? ThemeMode.dark : ThemeMode.light;

  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  const AndroidInitializationSettings androidSettings =
      AndroidInitializationSettings('@mipmap/ic_launcher');
  const DarwinInitializationSettings iosSettings = DarwinInitializationSettings(
    requestAlertPermission: true,
    requestBadgePermission: true,
    requestSoundPermission: true,
  );
  const InitializationSettings initSettings = InitializationSettings(
    android: androidSettings,
    iOS: iosSettings,
  );
  await flutterLocalNotificationsPlugin.initialize(
    initSettings,
    onDidReceiveNotificationResponse: (NotificationResponse response) {
      if (response.payload != null && response.payload!.isNotEmpty) {
        log("📲 Local Notification clicked: ${response.payload}");
        try {
          final data = jsonDecode(response.payload!);
          NotificationNavigationHelper.handleNavigation(data);
        } catch (e) {
          log("⚠️ Error parsing notification payload: $e");
          navigatorKey.currentState?.pushNamed('/notifications');
        }
      } else {
        navigatorKey.currentState?.pushNamed('/notifications');
      }
    },
  );

  const AndroidNotificationChannel channel = AndroidNotificationChannel(
    'high_importance_channel',
    'High Importance Notifications',
    description: 'This channel is used for important notifications.',
    importance: Importance.high,
  );

  await flutterLocalNotificationsPlugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >()
      ?.createNotificationChannel(channel);

  runApp(MyApp(initialTheme: initialTheme));
}

StreamSubscription<PhoneState>? _phoneSubscription;

Future<bool> _checkFirstLaunch() async {
  final prefs = await SharedPreferences.getInstance();
  final isFirstLaunch = prefs.getBool('isFirstLaunch') ?? true;

  if (isFirstLaunch) {
    await prefs.setBool('isFirstLaunch', false);
  }

  return isFirstLaunch;
}

// ✅ اتحول من StatelessWidget لـ StatefulWidget عشان نقدر نستخدم WidgetsBindingObserver
class MyApp extends StatefulWidget {
  final ThemeMode initialTheme;

  const MyApp({super.key, required this.initialTheme});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  // ✅ نحتفظ بمرجع للـ cubit عشان نقدر ننادي resyncToken() عليه لما الاب يرجع من الخلفية
  NotificationCubit? _notificationCubit;

  // ✅ لما الشاشة تلف، أعد بناء الـ ScreenUtilInit بالـ designSize الجديد
  // ✅ يتعمل مرة واحدة بس طول عمر الأبلكيشن
  late final Future<bool> _firstLaunch = _checkFirstLaunch();

  // ✅ حجم الشاشة الحالي، عشان نفرق بين اللف وفتح الكيبورد
  Size _lastSize =
      WidgetsBinding.instance.platformDispatcher.views.first.physicalSize;

  @override
  void didChangeMetrics() {
    final size =
        WidgetsBinding.instance.platformDispatcher.views.first.physicalSize;
    // الكيبورد مش بيغير physicalSize، اللف هو اللي بيغيره
    if (size == _lastSize || !mounted) return;
    _lastSize = size;
    setState(() {});
  }

  // ✅ Portrait: نفس الـ designSize القديم (مفيش تغيير)
  // ✅ Landscape: scale واحد للعرض والارتفاع (.w = .h = .sp) بدل 3.4 و 1.0
  Size _designSizeFor(BuildContext context) {
    final view = View.of(context);
    final screen = view.physicalSize / view.devicePixelRatio;

    if (screen.width <= screen.height) return const Size(375, 812); // portrait

    // التابلت 800 → 1.6 (قريب من حجم الخط في portrait) | الموبايل ~0.96
    final s = (screen.shortestSide / 375).clamp(0.85, 1.6);
    return Size(screen.width / s, screen.height / s);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // ✅ بينادى تلقائيًا لما حالة الاب تتغير (foreground/background/resumed/paused...)
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      log("📱 App resumed — resyncing FCM token and checking update");
      _notificationCubit?.resyncToken();
      final ctx = navigatorKey.currentContext;
      if (ctx != null) {
        UpdateService.checkForUpdate(ctx);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => ThemeCubit(widget.initialTheme)),
        BlocProvider(create: (_) => StagesCubit(StagesApiService())),
        BlocProvider(
          create: (_) {
            final cubit = NotificationCubit();
            cubit.initNotifications();
            _notificationCubit = cubit; // ✅ يتخزن في الـ nullable field
            return cubit; // ✅ ده بيترجع النوع الأصلي NotificationCubit مش nullable
          },
        ),
        BlocProvider(create: (_) => GetLeadsCubit(GetLeadsService())),
        BlocProvider<GetLeadsTeamLeaderCubit>(
          create: (_) => GetLeadsTeamLeaderCubit(GetLeadsService()),
        ),
        BlocProvider(create: (_) => GetManagerLeadsCubit(GetLeadsService())),
        BlocProvider(create: (_) => GetLeadsMarketerCubit(GetLeadsService())),
        BlocProvider(
          create: (_) => GetAllUsersCubit(GetAllUsersApiService()),
          //  ..fetchLeadsInTrash(),
        ),
        BlocProvider(
          create:
              (_) => GetalluserssignupCubit(GetAllUsersForSignupApiService()),
        ),
        BlocProvider<SalesCubit>(
          create:
              (context) => SalesCubit(GetAllSalesApiService())..fetchAllSales(),
        ),
        // BlocProvider(create: (_) => CommentsCubit(Newcommentsapiservice())),
      ],
      child: BlocBuilder<ThemeCubit, ThemeMode>(
        builder: (context, themeMode) {
          final designSize = _designSizeFor(context);
          final isLandscape = designSize.width > designSize.height;
          return ScreenUtilInit(
            designSize: designSize, // ✅ بدل const Size(375, 812)
            minTextAdapt: true,
            // ✅ في landscape بيعمل max(الارتفاع, 700) فبيكبّر الارتفاع في الموبايل
            splitScreenMode: !isLandscape,
            builder: (_, __) {
              // ... باقي الكود زي ما هو (NoInternetWrapper → MaterialApp)
              return NoInternetWrapper(
                child: MaterialApp(
                  title: 'Realatix CRM',
                  navigatorKey: navigatorKey,
                  navigatorObservers: [aiChatObserver],
                  builder:
                      (context, child) => AiChatOverlay(
                        navigatorKey: navigatorKey,
                        child: child!,
                      ),
                  debugShowCheckedModeBanner: false,
                  theme: ThemeData.light().copyWith(
                    textTheme: ThemeData.light().textTheme.apply(
                      fontFamily: 'Montserrat',
                    ),
                  ),

                  darkTheme: ThemeData.dark().copyWith(
                    textTheme: ThemeData.dark().textTheme.apply(
                      fontFamily: 'Montserrat',
                    ),
                  ),
                  themeMode: themeMode,
                  home: FutureBuilder<bool>(
                    future: _firstLaunch, // بدل _checkFirstLaunch()
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Scaffold(
                          body: Center(child: CircularProgressIndicator()),
                        );
                      }
                      final isFirstLaunch = snapshot.data ?? true;
                      return isFirstLaunch
                          ? const SplashScreen()
                          : const DeciderScreen();
                    },
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
