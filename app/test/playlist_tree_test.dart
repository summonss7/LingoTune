import 'package:flutter_test/flutter_test.dart';
import 'package:lingotune/models/playlist.dart';
import 'package:lingotune/utils/playlist_tree.dart';

Playlist p(
  String id, {
  String? parentId,
  bool isSystem = false,
  String? name,
  DateTime? createdAt,
  int songCount = 0,
}) {
  return Playlist(
    id: id,
    name: name ?? id,
    isSystem: isSystem,
    parentId: parentId,
    createdAt: createdAt,
    songCount: songCount,
  );
}

List<String> ids(List<PlaylistNode> nodes) => [for (final n in nodes) n.id];

List<String> rowIds(List<PlaylistTreeRow> rows) => [
      for (final r in rows) r.playlist.id,
    ];

void main() {
  group('Playlist.parentId', () {
    test('toJson → fromJson сохраняет родителя и остальные поля', () {
      final playlist = p(
        'child',
        parentId: 'group',
        name: 'Урок 1',
        createdAt: DateTime(2026, 12, 19, 12),
        songCount: 7,
      );
      final restored = Playlist.fromJson(playlist.toJson());
      expect(restored.parentId, 'group');
      expect(restored.name, 'Урок 1');
      expect(restored.songCount, 7);
      expect(restored.createdAt, DateTime(2026, 12, 19, 12));
    });

    test('нет родителя или пустая строка — верхний уровень', () {
      expect(p('a').toJson()['parentId'], isNull);
      expect(Playlist.fromJson({'id': 'a', 'name': 'a'}).parentId, isNull);
      expect(
        Playlist.fromJson({'id': 'a', 'name': 'a', 'parentId': ''}).parentId,
        isNull,
      );
    });

    test('copyWith: задать родителя и снять его', () {
      final top = p('a');
      final child = top.copyWith(parentId: 'g');
      expect(child.parentId, 'g');
      expect(top.parentId, isNull, reason: 'исходный не меняется');
      final moved = child.copyWith(clearParent: true);
      expect(moved.parentId, isNull);
      // Без clearParent null в parentId означает «не менять».
      expect(child.copyWith(name: 'new').parentId, 'g');
    });
  });

  group('buildPlaylistTree', () {
    test('дети под родителем, порядок уровня — исходный', () {
      final roots = buildPlaylistTree([
        p('fav', isSystem: true),
        p('arabic'),
        p('songs'),
        p('ar1', parentId: 'arabic'),
        p('en'),
        p('ar0', parentId: 'arabic'),
      ]);
      expect(ids(roots), ['fav', 'arabic', 'songs', 'en']);
      expect(ids(roots[1].children), ['ar1', 'ar0']);
      expect(roots[1].hasChildren, isTrue);
      expect(roots[2].hasChildren, isFalse);
    });

    test('вложенность любой глубины', () {
      final roots = buildPlaylistTree([
        p('a'),
        p('b', parentId: 'a'),
        p('c', parentId: 'b'),
      ]);
      expect([for (final n in roots.single.walk()) n.id], ['a', 'b', 'c']);
      expect(findPlaylistNode(roots, 'c')?.playlist.id, 'c');
      expect(findPlaylistNode(roots, 'zzz'), isNull);
    });

    test('родитель удалён — осиротевший остаётся на верхнем уровне', () {
      final roots = buildPlaylistTree([p('a'), p('orphan', parentId: 'gone')]);
      expect(ids(roots), ['a', 'orphan']);
      expect(roots.every((n) => !n.hasChildren), isTrue);
    });

    test('цикл ссылок разрывается, ни один плейлист не теряется', () {
      final all = [p('a', parentId: 'b'), p('b', parentId: 'a'), p('c')];
      final roots = buildPlaylistTree(all);
      expect(ids(roots), ['a', 'b', 'c']);
      final nested = [for (final r in roots) ...r.children];
      expect(nested, isEmpty);
    });
  });

  group('flattenPlaylistTree', () {
    final roots = buildPlaylistTree([
      p('g'),
      p('g1', parentId: 'g'),
      p('g2', parentId: 'g'),
      p('x', parentId: 'g1'),
      p('solo'),
    ]);

    test('свёрнутое дерево — только верхний уровень', () {
      final rows = flattenPlaylistTree(roots, expandedIds: const {});
      expect(rowIds(rows), ['g', 'solo']);
      expect(rows[0].hasChildren, isTrue);
      expect(rows[0].isExpanded, isFalse);
      expect(rows[1].isExpanded, isTrue, reason: 'без детей — «развёрнут»');
    });

    test('развёрнутая ветка — дети с глубиной, свёрнутая внутри — нет', () {
      final rows = flattenPlaylistTree(roots, expandedIds: {'g'});
      expect(rowIds(rows), ['g', 'g1', 'g2', 'solo']);
      expect([for (final r in rows) r.depth], [0, 1, 1, 0]);
      final deep = flattenPlaylistTree(roots, expandedIds: {'g', 'g1'});
      expect(rowIds(deep), ['g', 'g1', 'x', 'g2', 'solo']);
      expect([for (final r in deep) r.depth], [0, 1, 2, 1, 0]);
    });
  });

  group('sortPlaylistTree', () {
    test('сортирует каждый уровень, не перемешивая детей между родителями', () {
      final roots = buildPlaylistTree([
        p('b', name: 'Bravo', createdAt: DateTime(2020)),
        p('a', name: 'Alpha', createdAt: DateTime(2022)),
        p('a2', name: 'Zeta', parentId: 'a'),
        p('a1', name: 'Beta', parentId: 'a'),
      ]);
      sortPlaylistTree(
        roots,
        (x, y) => x.playlist.name.toLowerCase().compareTo(
              y.playlist.name.toLowerCase(),
            ),
      );
      expect(ids(roots), ['a', 'b']);
      expect(ids(roots[0].children), ['a1', 'a2']);
      sortPlaylistTree(
        roots,
        (x, y) => y.playlist.createdAt.compareTo(x.playlist.createdAt),
      );
      expect(ids(roots), ['a', 'b']);
    });

    test('равные сохраняют исходный порядок (стабильный тай-брейк)', () {
      final roots = buildPlaylistTree([
        p('1', name: 'Same', createdAt: DateTime(2020)),
        p('2', name: 'Same', createdAt: DateTime(2020)),
        p('3', name: 'Same', createdAt: DateTime(2020)),
      ]);
      sortPlaylistTree(
        roots,
        (a, b) => a.playlist.createdAt.compareTo(b.playlist.createdAt),
      );
      expect(ids(roots), ['1', '2', '3']);
    });
  });

  group('canMovePlaylistInto', () {
    final all = [
      p('g'),
      p('sub', parentId: 'g'),
      p('deep', parentId: 'sub'),
      p('solo'),
      p('fav', isSystem: true),
    ];

    test('в другого и на верхний уровень — можно', () {
      expect(canMovePlaylistInto(all, 'solo', parentId: 'g'), isTrue);
      expect(canMovePlaylistInto(all, 'solo'), isTrue);
      expect(canMovePlaylistInto(all, 'deep', parentId: 'solo'), isTrue);
      expect(canMovePlaylistInto(all, 'deep', parentId: 'sub'), isTrue);
    });

    test('в себя, в своего ребёнка и во внука — нельзя', () {
      expect(canMovePlaylistInto(all, 'g', parentId: 'g'), isFalse);
      expect(canMovePlaylistInto(all, 'g', parentId: 'sub'), isFalse);
      expect(canMovePlaylistInto(all, 'g', parentId: 'deep'), isFalse);
      expect(canMovePlaylistInto(all, 'sub', parentId: 'deep'), isFalse);
    });

    test('системные и неизвестные — нельзя', () {
      expect(canMovePlaylistInto(all, 'fav', parentId: 'g'), isFalse);
      expect(canMovePlaylistInto(all, 'solo', parentId: 'fav'), isFalse);
      expect(canMovePlaylistInto(all, 'nope', parentId: 'g'), isFalse);
      expect(canMovePlaylistInto(all, 'solo', parentId: 'nope'), isFalse);
    });
  });

  group('movableIntoRows', () {
    test('кандидаты — всё кроме себя, своих потомков и системных', () {
      final rows = movableIntoRows([
        p('fav', isSystem: true),
        p('g'),
        p('sub', parentId: 'g'),
        p('solo'),
      ], 'g');
      // Себя и своего потомка (sub) в список не предлагаем.
      expect(rowIds(rows), ['solo']);
    });

    test('кандидаты идут деревом — с глубиной для отступа', () {
      final rows = movableIntoRows([
        p('fav', isSystem: true),
        p('g'),
        p('sub', parentId: 'g'),
        p('solo'),
      ], 'solo');
      expect(rowIds(rows), ['g', 'sub']);
      expect([for (final r in rows) r.depth], [0, 1]);
    });
  });
}
