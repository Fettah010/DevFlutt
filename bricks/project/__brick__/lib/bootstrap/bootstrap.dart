import 'package:flutter/widgets.dart';
{{#hasBackgroundWork}}import 'package:workmanager/workmanager.dart';
import '../core/background_work/task_callback_dispatcher.dart';
{{/hasBackgroundWork}}{{#hasLocalNotifications}}import '../app/app_router.dart';
import '../core/notifications/local_notification_service.dart';
import '../core/notifications/notification_route_handler.dart';
{{/hasLocalNotifications}}

import '../app.dart';
{{#hasServices}}import '../app/app_services.dart';
{{/hasServices}}{{#hasFirebaseCore}}import '../core/firebase/firebase_initializer.dart';
{{/hasFirebaseCore}}{{#hasSupabaseCore}}import '../core/supabase/supabase_initializer.dart';
{{/hasSupabaseCore}}{{#hasAuthSupabase}}import '../core/auth/supabase/secure_storage_local_storage.dart';
import '../core/secure_storage/flutter_secure_store.dart';
{{/hasAuthSupabase}}import '../core/config/app_config.dart';
{{#hasLocalization}}import '../core/localization/app_formatters.dart';
{{/hasLocalization}}
{{#hasStateRiverpod}}import '../core/state/provider_scope.dart';
{{/hasStateRiverpod}}
/// Starts the application.
///
/// This is the only startup path. It resolves the compile-time configuration,
/// prepares the authentication provider, composes the selected services, wraps
/// the app in the provider scope when Riverpod is enabled, and runs it.
Future<void> bootstrap() async {
  debugPrint('Generated app bootstrap started.');
  WidgetsFlutterBinding.ensureInitialized();

  final config = AppConfig.fromEnvironment();
{{#hasLocalization}}  await AppFormatters.initialize();
{{/hasLocalization}}
{{#hasBackgroundWork}}  debugPrint('Generated app bootstrap initializing background work.');
  await Workmanager().initialize(backgroundTaskDispatcher);
  debugPrint('Generated app bootstrap background work is ready.');
{{/hasBackgroundWork}}{{#hasLocalNotifications}}  final router = buildAppRouter();
  final routeHandler = NotificationRouteHandler(router);
  debugPrint('Generated app bootstrap initializing local notifications.');
  await LocalNotificationService().initialize(
    onTap: (payload) {
      routeHandler.handle(payload);
    },
  );
  debugPrint('Generated app bootstrap local notifications are ready.');
{{/hasLocalNotifications}}
{{#hasFirebaseCore}}  await initializeFirebase();
{{/hasFirebaseCore}}{{#hasSupabaseCore}}{{#hasAuthSupabase}}  await initializeSupabaseCore(
    localStorage: SecureStorageLocalStorage(const FlutterSecureStore()),
  );
{{/hasAuthSupabase}}{{^hasAuthSupabase}}  await initializeSupabaseCore();
{{/hasAuthSupabase}}{{/hasSupabaseCore}}{{#hasServices}}  final services = buildAppServices(config);
{{#hasAuth}}  debugPrint('Generated app bootstrap restoring authentication session.');
  try {
    await services.authAdapter.restoreSession();
  } on Object {
    debugPrint('Generated app bootstrap session restoration failed.');
    try {
      await services.authAdapter.signOut();
    } on Object {
      debugPrint('Generated app bootstrap could not clear state after restore failure.');
    }
  }
{{/hasAuth}}{{/hasServices}}{{#hasStateRiverpod}}  runApp(AppProviderScope(child: DevFluttApp(config: config{{#hasServices}}, services: services{{/hasServices}}{{#hasLocalNotifications}}, router: router{{/hasLocalNotifications}})));
{{/hasStateRiverpod}}{{^hasStateRiverpod}}  runApp(DevFluttApp(config: config{{#hasServices}}, services: services{{/hasServices}}{{#hasLocalNotifications}}, router: router{{/hasLocalNotifications}}));
{{/hasStateRiverpod}}{{#hasLocalNotifications}}  routeHandler.applyPendingRouteAfterFirstFrame();
{{/hasLocalNotifications}}  debugPrint('Generated app bootstrap completed.');
}
