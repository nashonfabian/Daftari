import 'package:daftari/main.dart';
import 'package:daftari/page_entry.dart';
import 'package:daftari/page_store.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class MemoryPageStore implements PageStore {
  MemoryPageStore([List<PageEntry> initialPages = const []])
      : pages = [...initialPages] {
    for (final page in pages) {
      if (page.id != null && page.id! >= _nextId) _nextId = page.id! + 1;
    }
  }

  final List<PageEntry> pages;
  int _nextId = 1;

  @override
  Future<List<PageEntry>> getPages() async => [...pages]..sort((a, b) {
      final dateOrder = b.date.compareTo(a.date);
      return dateOrder == 0 ? (b.id ?? 0).compareTo(a.id ?? 0) : dateOrder;
    });

  @override
  Future<int> savePage(PageEntry page) async {
    final id = page.id ?? _nextId++;
    pages.removeWhere((saved) => saved.id == id);
    pages.add(
      PageEntry(id: id, title: page.title, body: page.body, date: page.date),
    );
    return id;
  }

  @override
  Future<void> deletePage(int id) async {
    pages.removeWhere((page) => page.id == id);
  }
}

void main() {
  testWidgets('search filters pages by title and body', (tester) async {
    final store = MemoryPageStore([
      PageEntry(
        id: 1,
        title: 'Market notes',
        body: 'Remember the green apples.',
        date: DateTime(2025, 1, 1),
      ),
      PageEntry(
        id: 2,
        title: 'Weekend',
        body: 'A quiet walk.',
        date: DateTime(2025, 1, 2),
      ),
    ]);
    await tester.pumpWidget(DaftariApp(store: store));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('page-search-field')),
      'apples',
    );
    await tester.pumpAndSettle();

    expect(find.text('Market notes'), findsOneWidget);
    expect(find.text('Weekend'), findsNothing);
  });

  testWidgets('autosaves a new page without pressing save', (tester) async {
    final store = MemoryPageStore();
    await tester.pumpWidget(DaftariApp(store: store));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Write your first page'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Autosaved note');
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pumpAndSettle();

    expect(store.pages, hasLength(1));
    expect(store.pages.single.title, 'Autosaved note');
    expect(find.text('Saved offline'), findsOneWidget);
  });

  testWidgets('numbered navigation opens the next page', (tester) async {
    final store = MemoryPageStore([
      PageEntry(
        id: 1,
        title: 'Oldest',
        body: 'First note',
        date: DateTime(2024, 1, 1),
      ),
      PageEntry(
        id: 2,
        title: 'Middle',
        body: 'Second note',
        date: DateTime(2025, 1, 1),
      ),
      PageEntry(
        id: 3,
        title: 'Newest',
        body: 'Third note',
        date: DateTime(2026, 1, 1),
      ),
    ]);
    await tester.pumpWidget(DaftariApp(store: store));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Newest'));
    await tester.pumpAndSettle();
    expect(find.text('Page 1 of 3'), findsOneWidget);

    await tester.tap(find.byTooltip('Next page'));
    await tester.pumpAndSettle();

    expect(find.text('Page 2 of 3'), findsOneWidget);
    expect(
        tester.widget<TextField>(find.byType(TextField).first).controller!.text,
        'Middle');
  });

  testWidgets('creates a page and saves an edited date', (tester) async {
    final store = MemoryPageStore();
    await tester.pumpWidget(DaftariApp(store: store));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Write your first page'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'My day');
    await tester.enterText(find.byType(TextField).at(1), 'A quiet day.');

    await tester.tap(find.byKey(const ValueKey('page-date-picker')));
    await tester.pumpAndSettle();
    final dayToSelect = DateTime.now().day == 1 ? '2' : '1';
    await tester.tap(find.text(dayToSelect).last);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pumpAndSettle();

    expect(store.pages, hasLength(1));
    expect(store.pages.single.date.day, int.parse(dayToSelect));

    await tester.tap(find.text('Save page'));
    await tester.pumpAndSettle();

    expect(store.pages, hasLength(1));
    expect(store.pages.single.title, 'My day');
    expect(store.pages.single.body, 'A quiet day.');
    expect(store.pages.single.date.day, int.parse(dayToSelect));
    expect(find.text('My day'), findsOneWidget);
  });
}
