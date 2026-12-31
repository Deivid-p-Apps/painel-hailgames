/// Gate do app: splash → onboarding → conexão → shell do painel.
library;

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/constants.dart';
import 'core/theme.dart';
import 'data/auth/session.dart';
import 'data/cache.dart';
import 'data/content_repository.dart';
import 'ui/connect/connect_screen.dart';
import 'ui/onboarding.dart';
import 'ui/shell.dart';
import 'ui/widgets/common.dart';

/// Escopo da sessão (injected por InheritedNotifier).
class SessionScope extends InheritedNotifier<SessionController> {
  const SessionScope({
    super.key,
    required SessionController notifier,
    required super.child,
  }) : super(notifier: notifier);

  static SessionController of(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<SessionScope>()!
          .notifier!;
}

/// Escopo do cache offline.
class CacheScope extends InheritedWidget {
  const CacheScope({super.key, required this.cache, required super.child});
  final CacheStore cache;

  static CacheStore of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<CacheScope>()!.cache;

  @override
  bool updateShouldNotify(CacheScope oldWidget) => cache != oldWidget.cache;
}

/// Escopo do repositório de conteúdo (dados do blog).
class RepositoryScope extends InheritedWidget {
  const RepositoryScope({super.key, required this.repo, required super.child});
  final ContentRepository repo;

  static ContentRepository of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<RepositoryScope>()!.repo;

  @override
  bool updateShouldNotify(RepositoryScope oldWidget) =>
      repo != oldWidget.repo;
}

class PainelHailGamesApp extends StatefulWidget {
  const PainelHailGamesApp({
    super.key,
    this.sessionOverride,
    this.prefsOverride,
    this.bindDeepLinks = true,
  });

  /// Injeta uma sessão alternativa (testes/preview).
  final SessionController? sessionOverride;

  /// Injeta prefs alternativas (testes) para não tocar em canais de plugin.
  final SharedPreferences? prefsOverride;
  final bool bindDeepLinks;

  @override
  State<PainelHailGamesApp> createState() => _PainelHailGamesAppState();
}

class _PainelHailGamesAppState extends State<PainelHailGamesApp> {
  late final SessionController session;
  late final DeepLinkBinder binder;
  SharedPreferences? _prefs;
  CacheStore? _cache;
  ContentRepository? _repo;
  String? _repoProjectId;
  bool _ready = false;
  bool _onboardingDone = false;

  @override
  void initState() {
    super.initState();
    session = widget.sessionOverride ?? SessionController();
    session.addListener(_onSessionChanged);
    binder = DeepLinkBinder(session);
    _bootstrap();
  }

  /// O build raiz não depende de InheritedWidget — sem este listener, trocar
  /// de projeto não recriaria o repositório nem recarregaria as telas.
  void _onSessionChanged() {
    if (!mounted || !_ready) return;
    final pid = session.project?.id;
    if (pid != _repoProjectId) {
      setState(() {});
    }
  }

  Future<void> _bootstrap() async {
    _prefs = widget.prefsOverride ?? await SharedPreferences.getInstance();
    _cache = CacheStore(_prefs!);
    _onboardingDone = _prefs!.getBool('onboarding_done') ?? false;
    await session.loadSavedProjectRef();
    await session.restore();
    if (widget.bindDeepLinks) {
      await binder.start();
    }
    if (mounted) setState(() => _ready = true);
  }

  Future<void> _finishOnboarding() async {
    await _prefs?.setBool('onboarding_done', true);
    setState(() => _onboardingDone = true);
  }

  @override
  void dispose() {
    session.removeListener(_onSessionChanged);
    binder.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cache = _cache;
    if (!_ready || cache == null) {
      return MaterialApp(
        title: 'Painel Hail Games',
        debugShowCheckedModeBanner: false,
        theme: buildHgTheme(),
        home: const _Splash(),
      );
    }
    // Escopos ACIMA do MaterialApp: rotas empurradas na Navigator raiz (sheets,
    // telas de edição) ficam FORA do `home` e precisam enxergar sessão, cache e
    // repositório — os escopos dentro do `home` não são visíveis para elas.
    final projectId = session.project?.id ?? kProjectRef;
    if (_repo == null || _repoProjectId != projectId) {
      _repo = ContentRepository(session.api, cache, projectRef: projectId);
      _repoProjectId = projectId;
    }
    return SessionScope(
      notifier: session,
      child: CacheScope(
        cache: cache,
        child: RepositoryScope(
          repo: _repo!,
          child: MaterialApp(
            title: 'Painel Hail Games',
            debugShowCheckedModeBanner: false,
            theme: buildHgTheme(),
            home: ListenableBuilder(
              listenable: session,
              builder: (context, _) {
                if (session.status == SessionStatus.loading) {
                  return const _Splash();
                }
                if (session.connected) {
                  return const Shell();
                }
                return _onboardingDone
                    ? const ConnectScreen()
                    : OnboardingFlow(onFinish: _finishOnboarding);
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const MascotHg(size: 88),
            const SizedBox(height: 16),
            const Text(
              'Painel Hail Games',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 20),
            const SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
          ],
        ),
      ),
    );
  }
}
