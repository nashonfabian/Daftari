import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'page_entry.dart';
import 'page_store.dart';

const _paper = Color(0xFFFFFEFA);
const _background = Color(0xFFF6F4EF);
const _ink = Color(0xFF252923);
const _muted = Color(0xFF777B72);
const _green = Color(0xFF47634F);

void main() {
  runApp(DaftariApp(store: SqlitePageStore.instance));
}

class DaftariApp extends StatelessWidget {
  const DaftariApp({super.key, required this.store});

  final PageStore store;

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Daftari',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          scaffoldBackgroundColor: _background,
          colorScheme: ColorScheme.fromSeed(
            seedColor: _green,
            surface: _paper,
          ),
          appBarTheme: const AppBarTheme(
            backgroundColor: _background,
            foregroundColor: _ink,
            elevation: 0,
          ),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: _paper,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.all(16),
          ),
        ),
        home: NotebookScreen(store: store),
      );
}

class NotebookScreen extends StatefulWidget {
  const NotebookScreen({super.key, required this.store});

  final PageStore store;

  @override
  State<NotebookScreen> createState() => _NotebookScreenState();
}

class _NotebookScreenState extends State<NotebookScreen> {
  final _searchController = TextEditingController();
  List<PageEntry> _pages = [];
  bool _loading = true;
  Object? _loadError;

  List<PageEntry> get _filteredPages {
    final query = _searchController.text.trim().toLowerCase();
    if (query.isEmpty) return _pages;
    return _pages.where((page) {
      return page.title.toLowerCase().contains(query) ||
          page.body.toLowerCase().contains(query) ||
          _formatDate(page.date).toLowerCase().contains(query);
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    _loadPages();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadPages() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final pages = await widget.store.getPages();
      if (!mounted) return;
      setState(() {
        _pages = pages;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = error;
      });
    }
  }

  Future<void> _editPage([PageEntry? page]) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => PageEditorScreen(
          store: widget.store,
          page: page,
          pages: _pages,
          initialIndex: page == null
              ? null
              : _pages.indexWhere((item) => item.id == page.id),
        ),
      ),
    );
    if (changed == true) await _loadPages();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Daftari',
          style: TextStyle(fontWeight: FontWeight.w700, letterSpacing: -0.5),
        ),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 20),
            child: Center(
              child: Text(
                'OFFLINE  |  PRIVATE',
                style: TextStyle(
                  color: _green,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.6,
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _loadError != null
                ? _ErrorState(error: _loadError!, onRetry: _loadPages)
                : _pages.isEmpty
                    ? _EmptyState(onNewPage: () => _editPage())
                    : RefreshIndicator(
                        onRefresh: _loadPages,
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(20, 12, 20, 96),
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'YOUR PAGES',
                                  style: TextStyle(
                                    color: _muted,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 1.1,
                                  ),
                                ),
                                Text(
                                  '${_pages.length} ${_pages.length == 1 ? 'page' : 'pages'}',
                                  style: const TextStyle(
                                    color: _muted,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              key: const ValueKey('page-search-field'),
                              controller: _searchController,
                              onChanged: (_) => setState(() {}),
                              decoration: InputDecoration(
                                hintText: 'Search pages...',
                                prefixIcon: const Icon(Icons.search),
                                suffixIcon: _searchController.text.isEmpty
                                    ? null
                                    : IconButton(
                                        tooltip: 'Clear search',
                                        onPressed: () {
                                          _searchController.clear();
                                          setState(() {});
                                        },
                                        icon: const Icon(Icons.close),
                                      ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            if (_filteredPages.isEmpty)
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 36),
                                child: Center(
                                  child: Text(
                                    'No pages match your search.',
                                    style: TextStyle(color: _muted),
                                  ),
                                ),
                              )
                            else
                              for (final page in _filteredPages)
                                _PageCard(
                                  page: page,
                                  pageNumber: _pages.indexOf(page) + 1,
                                  onTap: () => _editPage(page),
                                ),
                          ],
                        ),
                      ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _editPage(),
        tooltip: 'New page',
        backgroundColor: _green,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('New page'),
      ),
    );
  }
}

class _PageCard extends StatelessWidget {
  const _PageCard({
    required this.page,
    required this.pageNumber,
    required this.onTap,
  });

  final PageEntry page;
  final int pageNumber;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
        color: _paper,
        elevation: 0,
        margin: const EdgeInsets.only(bottom: 10),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFFE9E6DE)),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(17),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'PAGE $pageNumber',
                      style: const TextStyle(
                        color: _muted,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                      ),
                    ),
                    Text(
                      _formatDate(page.date),
                      style: const TextStyle(
                        color: _green,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                Text(
                  page.title.isEmpty ? 'Untitled page' : page.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (page.body.isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Text(
                    page.body,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: _muted, height: 1.4),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onNewPage});

  final VoidCallback onNewPage;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8EEE7),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: const Icon(Icons.menu_book_outlined,
                    size: 34, color: _green),
              ),
              const SizedBox(height: 20),
              const Text(
                'A little space for your thoughts.',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 19, fontWeight: FontWeight.w600, color: _ink),
              ),
              const SizedBox(height: 8),
              const Text(
                'Your pages stay private on this device.',
                textAlign: TextAlign.center,
                style: TextStyle(color: _muted),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: onNewPage,
                icon: const Icon(Icons.add),
                label: const Text('Write your first page'),
              ),
            ],
          ),
        ),
      );
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, color: Colors.red, size: 34),
              const SizedBox(height: 12),
              const Text('Could not load your pages.'),
              const SizedBox(height: 6),
              Text('$error',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: _muted)),
              const SizedBox(height: 12),
              TextButton(onPressed: onRetry, child: const Text('Try again')),
            ],
          ),
        ),
      );
}

class PageEditorScreen extends StatefulWidget {
  const PageEditorScreen({
    super.key,
    required this.store,
    required this.pages,
    this.page,
    this.initialIndex,
  });

  final PageStore store;
  final List<PageEntry> pages;
  final PageEntry? page;
  final int? initialIndex;

  @override
  State<PageEditorScreen> createState() => _PageEditorScreenState();
}

class _PageEditorScreenState extends State<PageEditorScreen> {
  late final TextEditingController _titleController;
  late final TextEditingController _bodyController;
  late DateTime _pageDate;
  late DateTime _initialDate;
  late List<PageEntry> _pages;
  PageEntry? _currentPage;
  int? _currentIndex;
  Timer? _autoSaveTimer;
  Future<void>? _saveInProgress;
  int _editVersion = 0;
  bool _saving = false;
  bool _dirty = false;
  bool _hasSavedChanges = false;
  bool _lastSaveSucceeded = true;
  String _saveStatus = 'Saved offline';

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.page?.title ?? '');
    _bodyController = TextEditingController(text: widget.page?.body ?? '');
    _pageDate = widget.page?.date ?? DateTime.now();
    _initialDate = _pageDate;
    _pages = [...widget.pages];
    _currentPage = widget.page;
    _currentIndex = widget.initialIndex;
    if (_currentPage == null) _saveStatus = 'Start writing to autosave';
  }

  @override
  void dispose() {
    _autoSaveTimer?.cancel();
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  void _markChanged() {
    _editVersion++;
    _autoSaveTimer?.cancel();
    setState(() {
      _dirty = true;
      _saveStatus = 'Unsaved changes';
    });
    _autoSaveTimer = Timer(const Duration(milliseconds: 700), () {
      _saveNow();
    });
  }

  Future<void> _pickDate() async {
    final chosen = await showDatePicker(
      context: context,
      initialDate: _pageDate,
      firstDate: DateTime(1900),
      lastDate: DateTime(2100),
      helpText: 'Choose page date',
    );
    if (chosen != null && chosen != _pageDate) {
      setState(() => _pageDate = chosen);
      _markChanged();
    }
  }

  Future<bool> _saveNow({bool force = false}) async {
    final activeSave = _saveInProgress;
    if (activeSave != null) {
      await activeSave;
      if (!_lastSaveSucceeded) return false;
    }
    if (!_dirty && !force) return true;

    final hasContent = _titleController.text.trim().isNotEmpty ||
        _bodyController.text.trim().isNotEmpty ||
        _pageDate != _initialDate;
    if (_currentPage == null && !hasContent && !force) {
      setState(() {
        _dirty = false;
        _saveStatus = 'Start writing to autosave';
      });
      return true;
    }

    final version = _editVersion;
    final page = PageEntry(
      id: _currentPage?.id,
      title: _titleController.text.trim().isEmpty
          ? 'Untitled page'
          : _titleController.text.trim(),
      body: _bodyController.text,
      date: _pageDate,
    );
    final saveCompleter = Completer<void>();
    _saveInProgress = saveCompleter.future;
    setState(() {
      _saving = true;
      _saveStatus = 'Saving...';
    });
    try {
      final id = await widget.store.savePage(page);
      final pages = await widget.store.getPages();
      if (!mounted) return false;
      setState(() {
        _pages = pages;
        final index = pages.indexWhere((saved) => saved.id == id);
        _currentIndex = index < 0 ? null : index;
        _currentPage = index < 0 ? page : pages[index];
        _dirty = version != _editVersion;
        _saving = false;
        _hasSavedChanges = true;
        _lastSaveSucceeded = true;
        _saveStatus = _dirty ? 'Unsaved changes' : 'Saved offline';
      });
      if (_dirty) {
        _autoSaveTimer?.cancel();
        _autoSaveTimer = Timer(const Duration(milliseconds: 200), () {
          _saveNow();
        });
      }
      return true;
    } catch (error) {
      _lastSaveSucceeded = false;
      if (mounted) {
        setState(() {
          _saving = false;
          _saveStatus = 'Save failed';
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save page: $error')),
        );
      }
      return false;
    } finally {
      saveCompleter.complete();
      if (identical(_saveInProgress, saveCompleter.future)) {
        _saveInProgress = null;
      }
    }
  }

  Future<void> _saveAndClose() async {
    _autoSaveTimer?.cancel();
    if (await _saveNow(force: true) && mounted) {
      Navigator.of(context).pop(_hasSavedChanges);
    }
  }

  Future<bool> _handleBack() async {
    _autoSaveTimer?.cancel();
    return _saveNow();
  }

  Future<void> _movePage(int direction) async {
    final index = _currentIndex;
    if (index == null || _saving) return;
    _autoSaveTimer?.cancel();
    if (!await _saveNow()) return;
    if (!mounted) return;
    final savedIndex = _currentIndex ?? index;
    if (savedIndex + direction < 0 || savedIndex + direction >= _pages.length) {
      return;
    }
    final nextIndex = savedIndex + direction;
    final nextPage = _pages[nextIndex];
    setState(() {
      _currentIndex = nextIndex;
      _currentPage = nextPage;
      _titleController.text = nextPage.title;
      _bodyController.text = nextPage.body;
      _pageDate = nextPage.date;
      _initialDate = nextPage.date;
      _dirty = false;
      _saveStatus = 'Saved offline';
    });
  }

  Future<void> _delete() async {
    final id = _currentPage?.id;
    if (id == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this page?'),
        content: const Text('This page will be permanently deleted.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    _autoSaveTimer?.cancel();
    try {
      await widget.store.deletePage(id);
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not delete page: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = _currentPage != null;
    // ignore: deprecated_member_use
    return WillPopScope(
      onWillPop: _handleBack,
      child: Scaffold(
        appBar: AppBar(
          title: Text(isEditing ? 'Edit page' : 'New page'),
          actions: [
            if (isEditing)
              IconButton(
                tooltip: 'Delete page',
                onPressed: _delete,
                icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
              ),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              if (isEditing)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                  child: Row(
                    children: [
                      IconButton(
                        tooltip: 'Previous page',
                        onPressed: _currentIndex != null &&
                                _currentIndex! > 0 &&
                                !_saving
                            ? () => _movePage(-1)
                            : null,
                        icon: const Icon(Icons.chevron_left),
                      ),
                      Expanded(
                        child: Text(
                          'Page ${(_currentIndex ?? 0) + 1} of ${_pages.length}',
                          key: const ValueKey('page-position'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: _muted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Next page',
                        onPressed: _currentIndex != null &&
                                _currentIndex! < _pages.length - 1 &&
                                !_saving
                            ? () => _movePage(1)
                            : null,
                        icon: const Icon(Icons.chevron_right),
                      ),
                    ],
                  ),
                ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                  children: [
                    TextField(
                      controller: _titleController,
                      onChanged: (_) => _markChanged(),
                      textCapitalization: TextCapitalization.sentences,
                      style: const TextStyle(
                          fontSize: 22, fontWeight: FontWeight.w600),
                      decoration: const InputDecoration(
                        labelText: 'Title',
                        hintText: 'Untitled page',
                      ),
                    ),
                    const SizedBox(height: 14),
                    Card(
                      color: _paper,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: const BorderSide(color: Color(0xFFE9E6DE)),
                      ),
                      child: ListTile(
                        key: const ValueKey('page-date-picker'),
                        onTap: _pickDate,
                        leading: const Icon(Icons.calendar_today_outlined,
                            color: _green),
                        title: const Text('PAGE DATE'),
                        subtitle: Text(_formatDate(_pageDate)),
                        trailing:
                            const Icon(Icons.edit_outlined, color: _muted),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _bodyController,
                      onChanged: (_) => _markChanged(),
                      textCapitalization: TextCapitalization.sentences,
                      keyboardType: TextInputType.multiline,
                      minLines: 12,
                      maxLines: null,
                      decoration: const InputDecoration(
                        labelText: 'Your thoughts',
                        hintText: 'Start writing...',
                        alignLabelWithHint: true,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _saveStatus,
                        key: const ValueKey('save-status'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: _saveStatus == 'Save failed'
                              ? Colors.redAccent
                              : _muted,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: _saving ? null : _saveAndClose,
                      child: const Text('Save page'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _formatDate(DateTime date) {
  const months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  return '${months[date.month - 1]} ${date.day}, ${date.year}';
}
