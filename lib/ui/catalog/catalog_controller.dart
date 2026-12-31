/// Controller do catálogo de jogos com reordenação e cache offline.
library;

import 'package:material_ui/material_ui.dart';

import '../../data/auth/session.dart';
import '../../data/content_repository.dart';
import '../../data/models.dart';

enum LoadState { loading, ready, error }

class CatalogController extends ChangeNotifier {
  CatalogController(this._repo);
  final ContentRepository _repo;

  LoadState state = LoadState.loading;
  List<CatalogGame> games = const [];
  bool offline = false;
  bool saving = false;
  String? error;

  bool refreshing = false;

  Future<void> load({bool pullToRefresh = false}) async {
    if (pullToRefresh) {
      refreshing = true;
      notifyListeners();
    } else {
      state = LoadState.loading;
      notifyListeners();
    }
    try {
      games = await _repo.catalog();
      offline = false;
      error = null;
      state = LoadState.ready;
    } catch (e) {
      final cached = _repo.catalogFromCache();
      if (cached != null) {
        games = cached;
        offline = true;
        state = LoadState.ready;
      } else {
        error = SessionController.friendlyError(
          e,
          fallback: 'Não foi possível carregar o catálogo.',
        );
        state = LoadState.error;
      }
    }
    notifyListeners();
  }

  /// Move um item de uma posição a outra e persiste a nova ordem.
  Future<void> reorder(int oldIndex, int newIndex) async {
    final list = List<CatalogGame>.of(games);
    final item = list.removeAt(oldIndex);
    list.insert(newIndex, item);
    games = list;
    notifyListeners();
    try {
      await _repo.reorderGames(list.map((g) => g.id).toList());
      error = null;
    } catch (e) {
      error = SessionController.friendlyError(
        e,
        fallback: 'Falha ao salvar a nova ordem.',
      );
      // Rollback: volta à ordem real do banco (a UI não pode mostrar
      // uma ordem que o site não usa).
      try {
        games = await _repo.catalog();
      } catch (_) {}
    }
    refreshing = false;
    notifyListeners();
  }

  Future<void> saveGame(CatalogGame game) async {
    saving = true;
    notifyListeners();
    try {
      if (game.id == 0) {
        await _repo.createGame(game);
      } else {
        await _repo.updateGame(game);
      }
      await load();
    } catch (e) {
      error = SessionController.friendlyError(
        e,
        fallback: 'Falha ao salvar o jogo.',
      );
      saving = false;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> deleteGame(int id) async {
    saving = true;
    notifyListeners();
    try {
      await _repo.deleteGame(id);
      await load();
    } catch (e) {
      error = SessionController.friendlyError(
        e,
        fallback: 'Falha ao excluir o jogo.',
      );
      saving = false;
      notifyListeners();
      rethrow;
    }
  }
}
