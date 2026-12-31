/// Controller da lista de postagens com busca/filtro e cache offline.
library;

import 'package:material_ui/material_ui.dart';

import '../../data/auth/session.dart';
import '../../data/content_repository.dart';
import '../../data/models.dart';

enum LoadState { loading, ready, error }

class PostsController extends ChangeNotifier {
  PostsController(this._repo);
  final ContentRepository _repo;

  LoadState state = LoadState.loading;
  List<PostSummary> posts = const [];
  bool offline = false;
  bool refreshing = false;
  String? error;

  String query = '';
  String statusFilter = 'all'; // all | published | draft
  String? categoryFilter;

  List<PostSummary> get filtered {
    final q = query.trim().toLowerCase();
    return posts.where((p) {
      if (statusFilter == 'published' && !p.published) return false;
      if (statusFilter == 'draft' && p.published) return false;
      if (categoryFilter != null &&
          !p.categories.contains(categoryFilter)) {
        return false;
      }
      if (q.isNotEmpty) {
        final hay = '${p.title} ${p.slug}'.toLowerCase();
        if (!hay.contains(q)) return false;
      }
      return true;
    }).toList();
  }

  void setQuery(String v) {
    query = v;
    notifyListeners();
  }

  void setStatusFilter(String v) {
    statusFilter = v;
    notifyListeners();
  }

  void setCategoryFilter(String? v) {
    categoryFilter = v;
    notifyListeners();
  }

  Future<void> load({bool pullToRefresh = false}) async {
    if (pullToRefresh) {
      refreshing = true;
      notifyListeners();
    } else {
      state = LoadState.loading;
      notifyListeners();
    }
    try {
      posts = await _repo.postsList();
      offline = false;
      error = null;
      state = LoadState.ready;
    } catch (e) {
      final cached = _repo.postsFromCache();
      if (cached != null) {
        posts = cached;
        offline = true;
        state = LoadState.ready;
      } else {
        error = SessionController.friendlyError(
          e,
          fallback: 'Não foi possível carregar as postagens.',
        );
        state = LoadState.error;
      }
    }
    refreshing = false;
    notifyListeners();
  }

  /// Recarrega silencioso após mutações (mantém a lista visível).
  Future<void> reloadAfterMutation() async {
    try {
      posts = await _repo.postsList();
      offline = false;
      error = null;
    } catch (e) {
      // Falhou a atualização PÓS-mutação: a lista pode estar defasada.
      offline = true;
      error = SessionController.friendlyError(
        e,
        fallback: 'Não foi possível atualizar a lista.',
      );
    }
    notifyListeners();
  }
}
