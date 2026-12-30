/// Controller do dashboard: carrega números reais com cache offline.
library;

import 'package:material_ui/material_ui.dart';

import '../../data/auth/session.dart';
import '../../data/content_repository.dart';
import '../../data/models.dart';

enum LoadState { loading, ready, error }

class DashboardController extends ChangeNotifier {
  DashboardController(this._repo);
  final ContentRepository _repo;

  LoadState state = LoadState.loading;
  DashboardStats? stats;
  bool offline = false;
  bool refreshing = false;
  String? error;

  Future<void> load({bool pullToRefresh = false}) async {
    if (pullToRefresh) {
      refreshing = true;
      notifyListeners();
    } else {
      state = LoadState.loading;
      notifyListeners();
    }
    try {
      stats = await _repo.dashboard();
      offline = false;
      error = null;
      state = LoadState.ready;
    } catch (e) {
      final cached = _repo.dashboardFromCache();
      if (cached != null) {
        stats = cached;
        offline = true;
        state = LoadState.ready;
      } else {
        error = SessionController.friendlyError(
          e,
          fallback: 'Não foi possível carregar as estatísticas.',
        );
        state = LoadState.error;
      }
    }
    refreshing = false;
    notifyListeners();
  }
}
