import '../models/playlist.dart';

/// Шаг отступа вложенной строки в дереве плейлистов (лог. px).
const double kPlaylistTreeIndent = 20;

/// Узел дерева плейлистов (lingotune-028): сам плейлист и вложенные в него.
/// Группой может стать любой пользовательский плейлист — свои песни при этом
/// остаются, просто внутри появляются другие плейлисты.
class PlaylistNode {
  PlaylistNode(this.playlist);

  final Playlist playlist;

  /// В порядке исходного списка (создания).
  final List<PlaylistNode> children = <PlaylistNode>[];

  bool get hasChildren => children.isNotEmpty;

  String get id => playlist.id;

  /// Сверху вниз, слева направо — в этом порядке «включается» раздел.
  Iterable<PlaylistNode> walk() sync* {
    yield this;
    for (final child in children) {
      yield* child.walk();
    }
  }
}

/// Строка развёрнутого списка дерева: узел + глубина + состояние ветки.
class PlaylistTreeRow {
  const PlaylistTreeRow({
    required this.node,
    required this.depth,
    required this.isExpanded,
  });

  final PlaylistNode node;
  final int depth;

  /// Ветка без детей считается развёрнутой.
  final bool isExpanded;

  Playlist get playlist => node.playlist;
  bool get hasChildren => node.hasChildren;
}

/// Строит лес из плоского списка: дети лежат под своими родителями, порядок
/// внутри уровня — как в исходном списке.
///
/// Страховка от битых данных: родитель удалён (или не доехал при импорте) —
/// плейлист остаётся на верхнем уровне; цикл ссылок разрывается, все его
/// узлы тоже поднимаются наверх. Ни один плейлист не пропадает из списка.
List<PlaylistNode> buildPlaylistTree(List<Playlist> playlists) {
  final byId = <String, Playlist>{for (final p in playlists) p.id: p};
  final nodes = <String, PlaylistNode>{
    for (final p in playlists) p.id: PlaylistNode(p),
  };
  final inCycle = _idsInReferenceCycle(byId);
  final roots = <PlaylistNode>[];
  for (final p in playlists) {
    final parentId = p.parentId;
    final node = nodes[p.id]!;
    if (parentId == null ||
        !nodes.containsKey(parentId) ||
        inCycle.contains(p.id)) {
      roots.add(node);
    } else {
      nodes[parentId]!.children.add(node);
    }
  }
  return roots;
}

/// Id из зацикленных цепочек родителей (A → B → A): до корня не подняться.
Set<String> _idsInReferenceCycle(Map<String, Playlist> byId) {
  final inCycle = <String>{};
  for (final id in byId.keys) {
    final chain = <String>[];
    final seen = <String>{};
    String? cursorId = id;
    while (cursorId != null && seen.add(cursorId)) {
      chain.add(cursorId);
      final parentId = byId[cursorId]!.parentId;
      cursorId =
          (parentId != null && byId.containsKey(parentId)) ? parentId : null;
    }
    if (cursorId != null) {
      // Повторились: цикл — от повторившегося узла до конца цепочки.
      inCycle.addAll(chain.sublist(chain.indexOf(cursorId)));
    }
  }
  return inCycle;
}

/// Разворачивает лес в список строк для ListView: свёрнутая ветка
/// показывает только узел, развёрнутая — узел и детей (рекурсивно).
List<PlaylistTreeRow> flattenPlaylistTree(
  Iterable<PlaylistNode> roots, {
  required Set<String> expandedIds,
}) {
  final rows = <PlaylistTreeRow>[];
  void visit(PlaylistNode node, int depth) {
    final expanded = !node.hasChildren || expandedIds.contains(node.id);
    rows.add(PlaylistTreeRow(node: node, depth: depth, isExpanded: expanded));
    if (expanded) {
      for (final child in node.children) {
        visit(child, depth + 1);
      }
    }
  }

  for (final root in roots) {
    visit(root, 0);
  }
  return rows;
}

/// Сортирует каждый уровень дерева одним порядком; равные не перемешиваются
/// (List.sort нестабильный) — тай-брейком служит исходный порядок уровня.
void sortPlaylistTree(
  List<PlaylistNode> nodes,
  int Function(PlaylistNode a, PlaylistNode b) compare,
) {
  final baseIndex = <String, int>{
    for (var i = 0; i < nodes.length; i++) nodes[i].playlist.id: i,
  };
  int tieBreak(PlaylistNode a, PlaylistNode b) =>
      (baseIndex[a.playlist.id] ?? 0).compareTo(baseIndex[b.playlist.id] ?? 0);
  nodes.sort((a, b) {
    final cmp = compare(a, b);
    return cmp != 0 ? cmp : tieBreak(a, b);
  });
  for (final node in nodes) {
    if (node.children.length > 1) {
      sortPlaylistTree(node.children, compare);
    }
  }
}

PlaylistNode? findPlaylistNode(Iterable<PlaylistNode> roots, String id) {
  for (final node in roots) {
    if (node.playlist.id == id) return node;
    final hit = findPlaylistNode(node.children, id);
    if (hit != null) return hit;
  }
  return null;
}

/// Можно ли переместить [playlistId] под [parentId] (null — верхний уровень).
/// Нельзя: системные плейлисты, неизвестные id, вложить плейлист в самого
/// себя или в свой вложенный (получился бы цикл).
bool canMovePlaylistInto(
  List<Playlist> playlists,
  String playlistId, {
  String? parentId,
}) {
  final byId = <String, Playlist>{for (final p in playlists) p.id: p};
  final moving = byId[playlistId];
  if (moving == null || moving.isSystem) return false;
  if (parentId == null) return true;
  final parent = byId[parentId];
  if (parent == null || parent.isSystem) return false;
  // Поднимаемся от нового родителя наверх — переносимый не должен встретиться.
  final visited = <String>{};
  var cursor = parent;
  while (true) {
    if (cursor.id == playlistId) return false;
    if (!visited.add(cursor.id)) return false;
    final nextId = cursor.parentId;
    if (nextId == null) return true;
    final next = byId[nextId];
    if (next == null) return true;
    cursor = next;
  }
}

/// Все узлы леса, в которые можно вложить [playlistId] (для «Переместить
/// в…»), — с глубиной для отступа.
List<PlaylistTreeRow> movableIntoRows(
  List<Playlist> playlists,
  String playlistId,
) {
  final roots = buildPlaylistTree(playlists);
  final allIds = <String>{for (final p in playlists) p.id};
  return flattenPlaylistTree(roots, expandedIds: allIds)
      .where(
        (row) => canMovePlaylistInto(
          playlists,
          playlistId,
          parentId: row.playlist.id,
        ),
      )
      .toList();
}
