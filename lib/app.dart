import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/app_languages.dart';
import 'core/app_settings.dart';
import 'core/nfc_availability.dart';
import 'core/scan_feedback.dart';
import 'core/screen_awake.dart';
import 'core/settings/settings_storage.dart';
import 'core/storage/app_storage.dart';
import 'core/theme.dart';
import 'data/catalog_store.dart';
import 'data/models/entity.dart';
import 'application/scan/scan_controller.dart';
import 'application/scan/scan_mode.dart';
import 'application/scan/scan_outcome.dart';
import 'application/scan/scan_signal_mapping.dart';
import 'data/photo_service.dart';
import 'features/catalog/catalog_page.dart';
import 'features/catalog/entity_contents_page.dart';
import 'features/catalog/entity_page.dart';
import 'features/catalog/new_entity_flow.dart';
import 'features/catalog/new_entity_sheet.dart';
import 'l10n/app_localizations.dart';

/// Корневой виджет приложения.
///
/// Здесь только склейка: тема, локаль, делегаты локализации и общий приём
/// обычных сканов — открыть содержимое отсканированной коробки или якоря либо
/// предложить завести незнакомую метку (FR-83, FR-84, FR-122, FR-191).
class KatalogizatorApp extends StatefulWidget {
  const KatalogizatorApp({super.key});

  @override
  State<KatalogizatorApp> createState() => _KatalogizatorAppState();
}

class _KatalogizatorAppState extends State<KatalogizatorApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  final GlobalKey<ScaffoldMessengerState> _messengerKey =
      GlobalKey<ScaffoldMessengerState>();
  late final PhotoService _photoService = PhotoService(
    dataRoot: context.read<AppStorage>().root,
  );
  ScanController? _scan;
  _ScanPauseObserver? _pauseObserver;
  StreamSubscription<ScanOutcome>? _outcomes;
  AppSettings? _settings;
  ScanFeedback? _feedback;
  CatalogStore? _store;
  bool _nfcNoticeShown = false;
  bool _saveErrorVisible = false;
  bool _keepScreenOn = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _settings = context.read<AppSettings>();
    _feedback ??= ScanFeedback(
      driver: const PlatformHapticDriver(),
      isEnabled: () => _settings?.scanFeedbackEnabled ?? true,
    );
    final ScanController scan = context.read<ScanController>();
    if (_scan != scan) {
      _scan?.removeListener(_onScanChanged);
      _outcomes?.cancel();
      _scan = scan;
      _pauseObserver = _ScanPauseObserver(scan);
      scan.addListener(_onScanChanged);
      _outcomes = scan.outcomes.listen(_onOutcome);
      // Состояние NFC уже могло быть проверено до первого кадра.
      WidgetsBinding.instance.addPostFrameCallback((_) => _onScanChanged());
    }

    final CatalogStore store = context.read<CatalogStore>();
    if (_store != store) {
      _store?.removeListener(_onStoreChanged);
      _store = store;
      store.addListener(_onStoreChanged);
      WidgetsBinding.instance.addPostFrameCallback((_) => _onStoreChanged());
    }
  }

  @override
  void dispose() {
    if (_keepScreenOn) {
      _keepScreenOn = false;
      unawaited(ScreenAwake.setKeepScreenOn(false));
    }
    _outcomes?.cancel();
    _scan?.removeListener(_onScanChanged);
    _store?.removeListener(_onStoreChanged);
    super.dispose();
  }

  void _onStoreChanged() {
    final bool hasError = _store?.lastSaveError != null;
    if (hasError == _saveErrorVisible) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      final CatalogStore? store = _store;
      final bool nowHasError = store?.lastSaveError != null;
      if (store == null || nowHasError == _saveErrorVisible) {
        return;
      }
      final BuildContext? context = _messengerKey.currentContext;
      final ScaffoldMessengerState? messenger = _messengerKey.currentState;
      if (context == null || messenger == null) {
        return;
      }
      final AppLocalizations l10n = AppLocalizations.of(context);
      _saveErrorVisible = nowHasError;
      if (nowHasError) {
        messenger.showMaterialBanner(
          MaterialBanner(
            content: Text(l10n.saveFailed),
            actions: <Widget>[
              TextButton(
                onPressed: () => unawaited(store.retrySave()),
                child: Text(l10n.retry),
              ),
            ],
          ),
        );
      } else {
        messenger.hideCurrentMaterialBanner();
      }
    });
  }

  void _onScanChanged() {
    _syncKeepScreenOn();
    final NfcAvailability? availability = _scan?.availability;
    if (availability == NfcAvailability.disabled) {
      if (_nfcNoticeShown) {
        return;
      }
      _nfcNoticeShown = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final BuildContext? context = _messengerKey.currentContext;
        if (context == null || !mounted) {
          return;
        }
        final AppLocalizations l10n = AppLocalizations.of(context);
        _messengerKey.currentState?.showSnackBar(
          SnackBar(content: Text(l10n.nfcDisabled)),
        );
      });
    } else if (availability != null) {
      _nfcNoticeShown = false;
    }
  }

  /// Держит экран включённым, пока идёт поиск «Бинго» или определение соседей.
  void _syncKeepScreenOn() {
    if (!mounted) {
      return;
    }
    final bool enabled = _scan?.mode.keepsScreenOn ?? false;
    if (_keepScreenOn == enabled) {
      return;
    }
    _keepScreenOn = enabled;
    unawaited(ScreenAwake.setKeepScreenOn(enabled));
  }

  void _onOutcome(ScanOutcome outcome) {
    final ScanFeedback? feedback = _feedback;
    if (feedback != null) {
      unawaited(feedback.play(signalForOutcome(outcome)));
    }
    if (outcome is OpenContentsOutcome) {
      unawaited(_openContents(outcome.entity));
    } else if (outcome is NewTagOutcome) {
      unawaited(_createFromTag(outcome.uid));
    }
  }

  /// Обычный скан известной метки: показать содержимое коробки или якоря.
  ///
  /// Если экран содержимого уже сверху, меняем его сущность на месте, не
  /// наращивая стек (FR-192).
  Future<void> _openContents(Entity entity) async {
    final NavigatorState? navigator = _navigatorKey.currentState;
    if (navigator == null) {
      return;
    }
    final Route<dynamic>? top = _pauseObserver?.currentRoute;
    if (top is EntityContentsRoute) {
      if (top.entityId.value != entity.id) {
        top.entityId.value = entity.id;
      }
      return;
    }
    final PhotoStorageMode storageMode = context
        .read<AppSettings>()
        .photoStorage;
    await navigator.push<void>(
      EntityContentsRoute(
        entityId: ValueNotifier<String>(entity.id),
        photoService: _photoService,
        storageMode: storageMode,
      ),
    );
  }

  /// Карточка сущности: открывается кнопкой с экрана содержимого и после
  /// создания по незнакомой метке.
  Future<void> _openCard(Entity entity) async {
    final NavigatorState? navigator = _navigatorKey.currentState;
    if (navigator == null) {
      return;
    }
    final PhotoStorageMode storageMode = context
        .read<AppSettings>()
        .photoStorage;
    await navigator.push<void>(
      MaterialPageRoute<void>(
        builder: (_) => EntityPage(
          entityId: entity.id,
          photoService: _photoService,
          storageMode: storageMode,
        ),
      ),
    );
  }

  Future<void> _createFromTag(String uid) async {
    final ScanController? scan = _scan;
    final NavigatorState? navigator = _navigatorKey.currentState;
    final BuildContext? context = navigator?.overlay?.context;
    if (scan == null || navigator == null || context == null) {
      return;
    }
    scan.pause();
    final EntityKind? kind = await showNewTagMenu(context, uid: uid);
    scan.resume();
    if (kind == null || !mounted || !context.mounted) {
      return;
    }
    final Entity? created = await createEntityWithDialog(
      context,
      kind: kind,
      nfcUid: uid,
      allowChooseExisting: true,
    );
    if (created == null || !mounted) {
      return;
    }
    await _openCard(created);
  }

  @override
  Widget build(BuildContext context) {
    final AppSettings settings = context.watch<AppSettings>();

    return MaterialApp(
      navigatorKey: _navigatorKey,
      scaffoldMessengerKey: _messengerKey,
      onGenerateTitle: (BuildContext context) =>
          AppLocalizations.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: settings.themeMode,
      // null — значит "как в системе": Flutter сам выберет из supportedLocales.
      locale: settings.locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: localesWithEnglishFallback(
        AppLocalizations.supportedLocales,
      ),
      navigatorObservers: <NavigatorObserver>[?_pauseObserver],
      home: const CatalogPage(),
    );
  }
}

/// Диалоги, меню и нижние шторки — это `PopupRoute`: пока они открыты, сканы
/// не обрабатываются.
class _ScanPauseObserver extends NavigatorObserver {
  _ScanPauseObserver(this._scan);

  final ScanController _scan;
  Route<dynamic>? _currentRoute;

  /// Верхний маршрут: по нему решаем, заменять ли уже открытый экран
  /// содержимого.
  Route<dynamic>? get currentRoute => _currentRoute;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _currentRoute = route;
    if (route is PopupRoute) {
      _scan.pause();
    }
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _currentRoute = previousRoute;
    if (route is PopupRoute) {
      _scan.resume();
    }
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route == _currentRoute) {
      _currentRoute = previousRoute;
    }
    if (route is PopupRoute) {
      _scan.resume();
    }
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    _currentRoute = newRoute;
    if (oldRoute is PopupRoute) {
      _scan.resume();
    }
    if (newRoute is PopupRoute) {
      _scan.pause();
    }
  }
}
