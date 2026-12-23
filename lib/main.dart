import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const DersAsistaniApp());
}

// ============================================================
// GLOBAL YARDIMCILAR
// ============================================================
String genId() =>
    '${DateTime.now().microsecondsSinceEpoch}_${Random().nextInt(99999)}';

Color hexColor(String hex) => Color(int.parse('FF$hex', radix: 16));

String formatSize(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
}

const kPaletteColors = [
  '1E293B',
  '2563EB',
  'DC2626',
  '16A34A',
  '9333EA',
  'EA580C',
  '0891B2',
  'DB2777',
];

const kFolderColors = [
  'F59E0B',
  '3B82F6',
  '10B981',
  '8B5CF6',
  'EF4444',
  'EC4899',
  '06B6D4',
  '64748B',
];

IconData extIcon(String ext) {
  switch (ext.toLowerCase()) {
    case 'pdf':
      return Icons.picture_as_pdf_rounded;
    case 'jpg':
    case 'jpeg':
    case 'png':
    case 'webp':
    case 'gif':
      return Icons.image_rounded;
    case 'doc':
    case 'docx':
    case 'txt':
    case 'md':
      return Icons.description_rounded;
    case 'ppt':
    case 'pptx':
      return Icons.slideshow_rounded;
    case 'xls':
    case 'xlsx':
    case 'csv':
      return Icons.table_chart_rounded;
    case 'zip':
    case 'rar':
    case '7z':
      return Icons.folder_zip_rounded;
    case 'mp4':
    case 'mkv':
    case 'mov':
      return Icons.video_file_rounded;
    case 'mp3':
    case 'wav':
    case 'm4a':
      return Icons.audio_file_rounded;
    default:
      return Icons.insert_drive_file_rounded;
  }
}

Color extColor(String ext) {
  switch (ext.toLowerCase()) {
    case 'pdf':
      return const Color(0xFFEF4444);
    case 'jpg':
    case 'jpeg':
    case 'png':
    case 'webp':
    case 'gif':
      return const Color(0xFF10B981);
    case 'doc':
    case 'docx':
    case 'txt':
    case 'md':
      return const Color(0xFF2563EB);
    case 'ppt':
    case 'pptx':
      return const Color(0xFFF97316);
    case 'xls':
    case 'xlsx':
    case 'csv':
      return const Color(0xFF16A34A);
    case 'zip':
    case 'rar':
    case '7z':
      return const Color(0xFF8B5CF6);
    default:
      return const Color(0xFF64748B);
  }
}

// ============================================================
// UYGULAMA KÖKÜ
// ============================================================
class DersAsistaniApp extends StatelessWidget {
  const DersAsistaniApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Ders Notlarım',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF4F46E5)),
        scaffoldBackgroundColor: const Color(0xFFF4F6FB),
      ),
      home: const MainShell(),
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width >= 720;
    final pages = const [
      NotebooksHomeScreen(),
      FileManagerScreen(),
    ];

    if (isWide) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: _tab,
              onDestinationSelected: (i) => setState(() => _tab = i),
              labelType: NavigationRailLabelType.all,
              backgroundColor: Colors.white,
              destinations: const [
                NavigationRailDestination(
                  icon: Icon(Icons.draw_outlined),
                  selectedIcon: Icon(Icons.draw_rounded),
                  label: Text('Defterler'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.folder_outlined),
                  selectedIcon: Icon(Icons.folder_rounded),
                  label: Text('Dosyalar'),
                ),
              ],
            ),
            const VerticalDivider(width: 1),
            Expanded(
              child: IndexedStack(index: _tab, children: pages),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      body: IndexedStack(index: _tab, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.draw_outlined),
            selectedIcon: Icon(Icons.draw_rounded),
            label: 'Defterler',
          ),
          NavigationDestination(
            icon: Icon(Icons.folder_outlined),
            selectedIcon: Icon(Icons.folder_rounded),
            label: 'Dosyalar',
          ),
        ],
      ),
    );
  }
}

// ============================================================
// BÖLÜM 1: KALEMLE NOT TUTMA (DEFTERLER & MODELLER)
// ============================================================
enum PageTemplate { plain, lined, grid, dotted }

class StrokePoint {
  final double x;
  final double y;

  const StrokePoint(this.x, this.y);

  Map<String, dynamic> toJson() => {
        'x': double.parse(x.toStringAsFixed(1)),
        'y': double.parse(y.toStringAsFixed(1)),
      };

  factory StrokePoint.fromJson(Map<String, dynamic> j) => StrokePoint(
        (j['x'] as num).toDouble(),
        (j['y'] as num).toDouble(),
      );
}

class PenStroke {
  final int colorValue;
  final double width;
  final bool isHighlighter;
  final List<StrokePoint> points;

  PenStroke({
    required this.colorValue,
    required this.width,
    required this.isHighlighter,
    required this.points,
  });

  Map<String, dynamic> toJson() => {
        'c': colorValue,
        'w': double.parse(width.toStringAsFixed(1)),
        'h': isHighlighter ? 1 : 0,
        'p': points.map((e) => e.toJson()).toList(),
      };

  factory PenStroke.fromJson(Map<String, dynamic> j) => PenStroke(
        colorValue: j['c'] as int,
        width: (j['w'] as num).toDouble(),
        isHighlighter: (j['h'] ?? 0) == 1,
        points: (j['p'] as List)
            .map((e) => StrokePoint.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class NotebookPageData {
  final String id;
  PageTemplate template;
  List<PenStroke> strokes;

  NotebookPageData({
    required this.id,
    this.template = PageTemplate.lined,
    List<PenStroke>? strokes,
  }) : strokes = strokes ?? [];

  Map<String, dynamic> toJson() => {
        'id': id,
        't': template.index,
        's': strokes.map((e) => e.toJson()).toList(),
      };

  factory NotebookPageData.fromJson(Map<String, dynamic> j) => NotebookPageData(
        id: j['id'] as String,
        template: PageTemplate.values[j['t'] as int? ?? 1],
        strokes: (j['s'] as List? ?? [])
            .map((e) => PenStroke.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class NotebookMeta {
  String id;
  String title;
  String colorHex;
  int pageCount;
  DateTime updatedAt;

  NotebookMeta({
    required this.id,
    required this.title,
    required this.colorHex,
    required this.pageCount,
    required this.updatedAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'colorHex': colorHex,
        'pageCount': pageCount,
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory NotebookMeta.fromJson(Map<String, dynamic> j) => NotebookMeta(
        id: j['id'] as String,
        title: j['title'] as String,
        colorHex: j['colorHex'] as String? ?? '4F46E5',
        pageCount: j['pageCount'] as int? ?? 1,
        updatedAt: DateTime.parse(j['updatedAt'] as String),
      );
}

class NotebookStorage {
  static Future<Directory> _baseDir() async {
    final doc = await getApplicationDocumentsDirectory();
    final dir = Directory('${doc.path}/notebooks_v2');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  static Future<List<NotebookMeta>> loadIndex() async {
    final dir = await _baseDir();
    final file = File('${dir.path}/index.json');
    if (!await file.exists()) return [];
    try {
      final list = jsonDecode(await file.readAsString()) as List;
      return list
          .map((e) => NotebookMeta.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> saveIndex(List<NotebookMeta> list) async {
    final dir = await _baseDir();
    final file = File('${dir.path}/index.json');
    await file.writeAsString(jsonEncode(list.map((e) => e.toJson()).toList()));
  }

  static Future<List<NotebookPageData>> loadPages(String notebookId) async {
    final dir = await _baseDir();
    final file = File('${dir.path}/nb_$notebookId.json');
    if (!await file.exists()) {
      return [NotebookPageData(id: genId())];
    }
    try {
      final list = jsonDecode(await file.readAsString()) as List;
      final pages = list
          .map((e) => NotebookPageData.fromJson(e as Map<String, dynamic>))
          .toList();
      return pages.isEmpty ? [NotebookPageData(id: genId())] : pages;
    } catch (_) {
      return [NotebookPageData(id: genId())];
    }
  }

  static Future<void> savePages(
      String notebookId, List<NotebookPageData> pages) async {
    final dir = await _baseDir();
    final file = File('${dir.path}/nb_$notebookId.json');
    await file.writeAsString(jsonEncode(pages.map((e) => e.toJson()).toList()));
  }

  static Future<void> deleteNotebookFile(String notebookId) async {
    final dir = await _baseDir();
    final file = File('${dir.path}/nb_$notebookId.json');
    if (await file.exists()) await file.delete();
  }
}

// ---------------- DEFTER LİSTESİ ----------------
class NotebooksHomeScreen extends StatefulWidget {
  const NotebooksHomeScreen({super.key});

  @override
  State<NotebooksHomeScreen> createState() => _NotebooksHomeScreenState();
}

class _NotebooksHomeScreenState extends State<NotebooksHomeScreen> {
  List<NotebookMeta> _notebooks = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await NotebookStorage.loadIndex();
    list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    if (mounted) {
      setState(() {
        _notebooks = list;
        _loading = false;
      });
    }
  }

  Future<void> _createNotebook() async {
    final res = await showDialog<NotebookMeta>(
      context: context,
      builder: (_) => const _NotebookDialog(),
    );
    if (res == null) return;
    setState(() => _notebooks.insert(0, res));
    await NotebookStorage.saveIndex(_notebooks);
    if (!mounted) return;
    await _openNotebook(res);
  }

  Future<void> _openNotebook(NotebookMeta nb) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CanvasEditorScreen(
          notebook: nb,
          onMetaChanged: () async {
            nb.updatedAt = DateTime.now();
            await NotebookStorage.saveIndex(_notebooks);
          },
        ),
      ),
    );
    _notebooks.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    if (mounted) setState(() {});
  }

  Future<void> _editNotebook(NotebookMeta nb) async {
    final res = await showDialog<NotebookMeta>(
      context: context,
      builder: (_) => _NotebookDialog(existing: nb),
    );
    if (res == null) return;
    setState(() {
      nb.title = res.title;
      nb.colorHex = res.colorHex;
    });
    await NotebookStorage.saveIndex(_notebooks);
  }

  Future<void> _deleteNotebook(NotebookMeta nb) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Defteri Sil'),
        content: Text('"${nb.title}" defteri ve tüm sayfaları silinecek.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Vazgeç')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sil'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await NotebookStorage.deleteNotebookFile(nb.id);
      setState(() => _notebooks.remove(nb));
      await NotebookStorage.saveIndex(_notebooks);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('El Yazısı Defterlerim',
            style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _notebooks.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.draw_rounded,
                          size: 72,
                          color: const Color(0xFF4F46E5).withValues(alpha: 0.45)),
                      const SizedBox(height: 16),
                      const Text('Henüz defter yok',
                          style: TextStyle(
                              fontSize: 19, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 6),
                      const Text('Kalemle not tutmak için yeni bir defter oluştur.',
                          style: TextStyle(color: Colors.grey)),
                    ],
                  ),
                )
              : GridView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 230,
                    mainAxisSpacing: 14,
                    crossAxisSpacing: 14,
                    childAspectRatio: 0.85,
                  ),
                  itemCount: _notebooks.length,
                  itemBuilder: (_, i) {
                    final nb = _notebooks[i];
                    final color = hexColor(nb.colorHex);
                    return Material(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      elevation: 2,
                      shadowColor: color.withValues(alpha: 0.25),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () => _openNotebook(nb),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: Container(
                                decoration: BoxDecoration(
                                  color: color.withValues(alpha: 0.14),
                                  borderRadius: const BorderRadius.vertical(
                                      top: Radius.circular(20)),
                                  border: Border(
                                    left: BorderSide(color: color, width: 8),
                                  ),
                                ),
                                child: Stack(
                                  children: [
                                    Center(
                                      child: Icon(Icons.menu_book_rounded,
                                          size: 52, color: color),
                                    ),
                                    Positioned(
                                      top: 6,
                                      right: 4,
                                      child: PopupMenuButton<String>(
                                        onSelected: (v) {
                                          if (v == 'edit') _editNotebook(nb);
                                          if (v == 'del') _deleteNotebook(nb);
                                        },
                                        itemBuilder: (_) => const [
                                          PopupMenuItem(
                                              value: 'edit',
                                              child: Text('Düzenle')),
                                          PopupMenuItem(
                                              value: 'del',
                                              child: Text('Sil',
                                                  style: TextStyle(
                                                      color: Colors.red))),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    nb.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    '${nb.pageCount} sayfa',
                                    style: TextStyle(
                                        fontSize: 12, color: Colors.grey[600]),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createNotebook,
        icon: const Icon(Icons.add),
        label: const Text('Yeni Defter'),
      ),
    );
  }
}

class _NotebookDialog extends StatefulWidget {
  final NotebookMeta? existing;
  const _NotebookDialog({this.existing});

  @override
  State<_NotebookDialog> createState() => _NotebookDialogState();
}

class _NotebookDialogState extends State<_NotebookDialog> {
  late final TextEditingController _ctrl;
  late String _color;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.existing?.title ?? '');
    _color = widget.existing?.colorHex ?? kFolderColors[1];
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.existing == null ? 'Yeni Defter' : 'Defteri Düzenle'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _ctrl,
              autofocus: true,
              decoration: InputDecoration(
                labelText: 'Defter Adı',
                hintText: 'Örn: Lineer Cebir',
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 16),
            const Text('Kapak Rengi',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: kFolderColors.map((hex) {
                final c = hexColor(hex);
                final sel = hex == _color;
                return GestureDetector(
                  onTap: () => setState(() => _color = hex),
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: c,
                      shape: BoxShape.circle,
                      border: sel
                          ? Border.all(color: Colors.black87, width: 3)
                          : null,
                    ),
                    child: sel
                        ? const Icon(Icons.check, color: Colors.white, size: 18)
                        : null,
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context), child: const Text('İptal')),
        FilledButton(
          onPressed: () {
            final t = _ctrl.text.trim();
            if (t.isEmpty) return;
            Navigator.pop(
              context,
              NotebookMeta(
                id: widget.existing?.id ?? genId(),
                title: t,
                colorHex: _color,
                pageCount: widget.existing?.pageCount ?? 1,
                updatedAt: DateTime.now(),
              ),
            );
          },
          child: Text(widget.existing == null ? 'Oluştur' : 'Kaydet'),
        ),
      ],
    );
  }
}

// ---------------- ÇİZİM EDİTÖRÜ (KASMA KARŞITI 2 KATMANLI MOTOR) ----------------
enum DrawTool { pen, highlighter, eraser, pan }

class CanvasEditorScreen extends StatefulWidget {
  final NotebookMeta notebook;
  final Future<void> Function() onMetaChanged;

  const CanvasEditorScreen({
    super.key,
    required this.notebook,
    required this.onMetaChanged,
  });

  @override
  State<CanvasEditorScreen> createState() => _CanvasEditorScreenState();
}

class _CanvasEditorScreenState extends State<CanvasEditorScreen> {
  static const double _pageWidth = 1000;
  static const double _pageHeight = 1414;

  List<NotebookPageData> _pages = [];
  int _pageIndex = 0;
  bool _loading = true;

  // Araç ayarları
  DrawTool _tool = DrawTool.pen;
  Color _penColor = const Color(0xFF1E293B);
  double _penWidth = 3.0;
  bool _stylusOnly = false; // Avuç içi reddi modu

  // Çizim performansı için iki ayrı katman bildirimcisi
  int _committedVersion = 0;
  final ValueNotifier<PenStroke?> _activeStrokeNotifier = ValueNotifier(null);
  final List<PenStroke> _redoStack = [];
  Timer? _saveTimer;
  final TransformationController _transformCtrl = TransformationController();

  NotebookPageData get _currentPage => _pages[_pageIndex];

  @override
  void initState() {
    super.initState();
    _loadPages();
  }

  Future<void> _loadPages() async {
    final p = await NotebookStorage.loadPages(widget.notebook.id);
    if (mounted) {
      setState(() {
        _pages = p;
        _loading = false;
        _committedVersion++;
      });
    }
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    _saveNow();
    _activeStrokeNotifier.dispose();
    _transformCtrl.dispose();
    super.dispose();
  }

  void _scheduleSave() {
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 600), _saveNow);
  }

  Future<void> _saveNow() async {
    if (_pages.isEmpty) return;
    widget.notebook.pageCount = _pages.length;
    await NotebookStorage.savePages(widget.notebook.id, _pages);
    await widget.onMetaChanged();
  }

  bool _acceptPointer(PointerDeviceKind kind) {
    if (!_stylusOnly) return true;
    return kind == PointerDeviceKind.stylus ||
        kind == PointerDeviceKind.invertedStylus ||
        kind == PointerDeviceKind.mouse;
  }

  void _onPointerDown(PointerDownEvent e) {
    if (_tool == DrawTool.pan) return;
    if (!_acceptPointer(e.kind)) return;

    final p = e.localPosition;
    if (p.dx < 0 || p.dy < 0 || p.dx > _pageWidth || p.dy > _pageHeight) return;

    if (_tool == DrawTool.eraser) {
      _eraseAt(p);
      return;
    }

    _redoStack.clear();
    final isHi = _tool == DrawTool.highlighter;
    _activeStrokeNotifier.value = PenStroke(
      colorValue: _penColor.toARGB32(),
      width: isHi ? max(16.0, _penWidth * 4.5) : _penWidth,
      isHighlighter: isHi,
      points: [StrokePoint(p.dx, p.dy)],
    );
  }

  void _onPointerMove(PointerMoveEvent e) {
    if (_tool == DrawTool.pan) return;
    if (!_acceptPointer(e.kind)) return;

    final p = e.localPosition;
    if (_tool == DrawTool.eraser) {
      _eraseAt(p);
      return;
    }

    final current = _activeStrokeNotifier.value;
    if (current == null) return;

    final last = current.points.last;
    final dx = p.dx - last.x;
    final dy = p.dy - last.y;
    // Gereksiz mikro noktaları ele -> uzun notlarda maksimum hız
    if (dx * dx + dy * dy < 2.2) return;

    current.points.add(StrokePoint(
      p.dx.clamp(0.0, _pageWidth),
      p.dy.clamp(0.0, _pageHeight),
    ));
    // Sadece üst katmandaki tek çizgi yeniden çizilir
    _activeStrokeNotifier.notifyListeners();
  }

  void _onPointerUp(PointerUpEvent e) {
    final current = _activeStrokeNotifier.value;
    if (current == null) return;
    _activeStrokeNotifier.value = null;

    if (current.points.isNotEmpty) {
      setState(() {
        _currentPage.strokes.add(current);
        _committedVersion++;
      });
      _scheduleSave();
    }
  }

  void _eraseAt(Offset pos) {
    final strokes = _currentPage.strokes;
    bool removed = false;
    const hitRadiusSq = 18.0 * 18.0;

    for (int i = strokes.length - 1; i >= 0; i--) {
      final pts = strokes[i].points;
      for (final pt in pts) {
        final dx = pt.x - pos.dx;
        final dy = pt.y - pos.dy;
        if (dx * dx + dy * dy <= hitRadiusSq) {
          strokes.removeAt(i);
          removed = true;
          break;
        }
      }
      if (removed) break;
    }

    if (removed) {
      setState(() => _committedVersion++);
      _scheduleSave();
    }
  }

  void _undo() {
    if (_currentPage.strokes.isEmpty) return;
    setState(() {
      _redoStack.add(_currentPage.strokes.removeLast());
      _committedVersion++;
    });
    _scheduleSave();
  }

  void _redo() {
    if (_redoStack.isEmpty) return;
    setState(() {
      _currentPage.strokes.add(_redoStack.removeLast());
      _committedVersion++;
    });
    _scheduleSave();
  }

  void _addPage() {
    setState(() {
      _pages.add(NotebookPageData(
        id: genId(),
        template: _currentPage.template,
      ));
      _pageIndex = _pages.length - 1;
      _redoStack.clear();
      _committedVersion++;
    });
    _scheduleSave();
  }

  void _goToPage(int idx) {
    if (idx < 0 || idx >= _pages.length) return;
    setState(() {
      _pageIndex = idx;
      _redoStack.clear();
      _committedVersion++;
    });
  }

  void _clearPage() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sayfayı Temizle'),
        content: const Text('Bu sayfadaki tüm çizimler silinecek.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Vazgeç')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Temizle'),
          ),
        ],
      ),
    );
    if (ok == true) {
      setState(() {
        _currentPage.strokes.clear();
        _redoStack.clear();
        _committedVersion++;
      });
      _scheduleSave();
    }
  }

  void _cycleTemplate() {
    final vals = PageTemplate.values;
    final next = vals[(_currentPage.template.index + 1) % vals.length];
    setState(() {
      _currentPage.template = next;
    });
    _scheduleSave();
  }

  String _templateName(PageTemplate t) {
    switch (t) {
      case PageTemplate.plain:
        return 'Düz';
      case PageTemplate.lined:
        return 'Çizgili';
      case PageTemplate.grid:
        return 'Kareli';
      case PageTemplate.dotted:
        return 'Noktalı';
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: const Color(0xFFE2E8F0),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 1,
        title: Text(widget.notebook.title,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        actions: [
          IconButton(
            tooltip: 'Geri Al',
            onPressed: _currentPage.strokes.isNotEmpty ? _undo : null,
            icon: const Icon(Icons.undo_rounded),
          ),
          IconButton(
            tooltip: 'İleri Al',
            onPressed: _redoStack.isNotEmpty ? _redo : null,
            icon: const Icon(Icons.redo_rounded),
          ),
          TextButton.icon(
            onPressed: _cycleTemplate,
            icon: const Icon(Icons.grid_on_rounded, size: 18),
            label: Text(_templateName(_currentPage.template)),
          ),
          IconButton(
            tooltip: _stylusOnly ? 'Sadece Kalem (Açık)' : 'Kalem + Parmak',
            onPressed: () {
              setState(() => _stylusOnly = !_stylusOnly);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  duration: const Duration(seconds: 2),
                  content: Text(_stylusOnly
                      ? 'Avuç içi reddi açık: Sadece kalem çizer'
                      : 'Kalem ve parmak çizimi açık'),
                ),
              );
            },
            icon: Icon(
              _stylusOnly ? Icons.edit_off_rounded : Icons.touch_app_rounded,
              color: _stylusOnly ? const Color(0xFF4F46E5) : Colors.grey[700],
            ),
          ),
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'reset_zoom') {
                _transformCtrl.value = Matrix4.identity();
              } else if (v == 'clear') {
                _clearPage();
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                  value: 'reset_zoom', child: Text('Yakınlaştırmayı Sıfırla')),
              PopupMenuItem(
                value: 'clear',
                child: Text('Sayfayı Temizle',
                    style: TextStyle(color: Colors.red)),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          // Üst Araç Çubuğu
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _toolBtn(DrawTool.pen, Icons.edit_rounded, 'Kalem'),
                  _toolBtn(DrawTool.highlighter, Icons.highlight_rounded,
                      'Fosforlu'),
                  _toolBtn(DrawTool.eraser, Icons.auto_fix_high_rounded,
                      'Silgi'),
                  _toolBtn(DrawTool.pan, Icons.pan_tool_rounded, 'Kaydır'),
                  const SizedBox(width: 10),
                  const SizedBox(height: 24, child: VerticalDivider(width: 1)),
                  const SizedBox(width: 10),
                  ...kPaletteColors.map((hex) {
                    final c = hexColor(hex);
                    final sel = _penColor.toARGB32() == c.toARGB32() &&
                        _tool != DrawTool.eraser;
                    return GestureDetector(
                      onTap: () => setState(() {
                        _penColor = c;
                        if (_tool == DrawTool.eraser || _tool == DrawTool.pan) {
                          _tool = DrawTool.pen;
                        }
                      }),
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          color: c,
                          shape: BoxShape.circle,
                          border: sel
                              ? Border.all(
                                  color: Colors.black87, width: 2.5)
                              : Border.all(color: Colors.black12),
                        ),
                      ),
                    );
                  }),
                  const SizedBox(width: 10),
                  const SizedBox(height: 24, child: VerticalDivider(width: 1)),
                  const SizedBox(width: 6),
                  SizedBox(
                    width: 110,
                    child: Slider(
                      value: _penWidth,
                      min: 1.5,
                      max: 12.0,
                      onChanged: (v) => setState(() => _penWidth = v),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Çizim Alanı
          Expanded(
            child: InteractiveViewer(
              transformationController: _transformCtrl,
              panEnabled: _tool == DrawTool.pan,
              scaleEnabled: true,
              minScale: 0.5,
              maxScale: 4.0,
              boundaryMargin: const EdgeInsets.all(200),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: FittedBox(
                    fit: BoxFit.contain,
                    child: SizedBox(
                      width: _pageWidth,
                      height: _pageHeight,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          boxShadow: const [
                            BoxShadow(
                                color: Colors.black12,
                                blurRadius: 16,
                                offset: Offset(0, 6)),
                          ],
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: Listener(
                            behavior: HitTestBehavior.opaque,
                            onPointerDown: _onPointerDown,
                            onPointerMove: _onPointerMove,
                            onPointerUp: _onPointerUp,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                // 1. Arka Plan Şablonu (Önbellekli)
                                RepaintBoundary(
                                  child: CustomPaint(
                                    painter: _PaperTemplatePainter(
                                        _currentPage.template),
                                  ),
                                ),
                                // 2. Bitmiş Çizgiler (Önbellekli - Kasmayı Önler!)
                                RepaintBoundary(
                                  child: CustomPaint(
                                    painter: _CommittedStrokesPainter(
                                      strokes: _currentPage.strokes,
                                      version: _committedVersion,
                                    ),
                                  ),
                                ),
                                // 3. Sadece O An Çizilen Tek Çizgi
                                ValueListenableBuilder<PenStroke?>(
                                  valueListenable: _activeStrokeNotifier,
                                  builder: (_, stroke, __) => CustomPaint(
                                    painter: _ActiveStrokePainter(stroke),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Alt Sayfa Geçiş Çubuğu
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  onPressed:
                      _pageIndex > 0 ? () => _goToPage(_pageIndex - 1) : null,
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                Text(
                  'Sayfa ${_pageIndex + 1} / ${_pages.length}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                IconButton(
                  onPressed: _pageIndex < _pages.length - 1
                      ? () => _goToPage(_pageIndex + 1)
                      : null,
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
                const SizedBox(width: 12),
                FilledButton.tonalIcon(
                  onPressed: _addPage,
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Sayfa Ekle'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _toolBtn(DrawTool t, IconData icon, String label) {
    final sel = _tool == t;
    return Padding(
      padding: const EdgeInsets.only(right: 4),
      child: ChoiceChip(
        selected: sel,
        onSelected: (_) => setState(() => _tool = t),
        avatar: Icon(icon, size: 18),
        label: Text(label, style: const TextStyle(fontSize: 12)),
        visualDensity: VisualDensity.compact,
      ),
    );
  }
}

class _PaperTemplatePainter extends CustomPainter {
  final PageTemplate template;
  const _PaperTemplatePainter(this.template);

  @override
  void paint(Canvas canvas, Size size) {
    if (template == PageTemplate.plain) return;

    final paint = Paint()
      ..color = const Color(0xFFCBD5E1)
      ..strokeWidth = 1.0;

    const step = 36.0;
    if (template == PageTemplate.lined) {
      final marginPaint = Paint()
        ..color = const Color(0xFFFCA5A5)
        ..strokeWidth = 1.4;
      canvas.drawLine(const Offset(84, 0), Offset(84, size.height), marginPaint);
      for (double y = step * 2; y < size.height; y += step) {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
      }
    } else if (template == PageTemplate.grid) {
      for (double x = step; x < size.width; x += step) {
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
      }
      for (double y = step; y < size.height; y += step) {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
      }
    } else if (template == PageTemplate.dotted) {
      paint.color = const Color(0xFF94A3B8);
      for (double y = step; y < size.height; y += step) {
        for (double x = step; x < size.width; x += step) {
          canvas.drawCircle(Offset(x, y), 1.6, paint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PaperTemplatePainter old) =>
      old.template != template;
}

void _drawSingleStroke(Canvas canvas, PenStroke s) {
  if (s.points.isEmpty) return;
  final paint = Paint()
    ..color = s.isHighlighter
        ? Color(s.colorValue).withValues(alpha: 0.32)
        : Color(s.colorValue)
    ..strokeWidth = s.width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..style = PaintingStyle.stroke;

  if (s.points.length == 1) {
    final p = s.points.first;
    canvas.drawCircle(Offset(p.x, p.y), s.width / 2,
        paint..style = PaintingStyle.fill);
    return;
  }

  final path = Path()..moveTo(s.points.first.x, s.points.first.y);
  for (int i = 1; i < s.points.length; i++) {
    path.lineTo(s.points[i].x, s.points[i].y);
  }
  canvas.drawPath(path, paint);
}

class _CommittedStrokesPainter extends CustomPainter {
  final List<PenStroke> strokes;
  final int version;

  const _CommittedStrokesPainter({
    required this.strokes,
    required this.version,
  });

  @override
  void paint(Canvas canvas, Size size) {
    for (final s in strokes) {
      _drawSingleStroke(canvas, s);
    }
  }

  @override
  bool shouldRepaint(covariant _CommittedStrokesPainter old) =>
      old.version != version;
}

class _ActiveStrokePainter extends CustomPainter {
  final PenStroke? stroke;
  const _ActiveStrokePainter(this.stroke);

  @override
  void paint(Canvas canvas, Size size) {
    final s = stroke;
    if (s != null) _drawSingleStroke(canvas, s);
  }

  @override
  bool shouldRepaint(covariant _ActiveStrokePainter old) => true;
}

// ============================================================
// BÖLÜM 2: PC TARZI DOSYA & PDF YÖNETİCİSİ
// ============================================================
class FileNode {
  String id;
  String name;
  bool isFolder;
  String? parentId;
  String colorHex;
  String? path;
  String ext;
  int sizeBytes;
  DateTime updatedAt;

  FileNode({
    required this.id,
    required this.name,
    required this.isFolder,
    this.parentId,
    this.colorHex = 'F59E0B',
    this.path,
    this.ext = '',
    this.sizeBytes = 0,
    required this.updatedAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'isFolder': isFolder,
        'parentId': parentId,
        'colorHex': colorHex,
        'path': path,
        'ext': ext,
        'sizeBytes': sizeBytes,
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory FileNode.fromJson(Map<String, dynamic> j) => FileNode(
        id: j['id'] as String,
        name: j['name'] as String,
        isFolder: j['isFolder'] as bool? ?? false,
        parentId: j['parentId'] as String?,
        colorHex: j['colorHex'] as String? ?? 'F59E0B',
        path: j['path'] as String?,
        ext: j['ext'] as String? ?? '',
        sizeBytes: j['sizeBytes'] as int? ?? 0,
        updatedAt: DateTime.parse(j['updatedAt'] as String),
      );
}

class FileNodeStorage {
  static Future<Directory> _baseDir() async {
    final doc = await getApplicationDocumentsDirectory();
    final dir = Directory('${doc.path}/files_v2');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  static Future<String> storagePath() async {
    final d = await _baseDir();
    final fDir = Directory('${d.path}/blob');
    if (!await fDir.exists()) await fDir.create(recursive: true);
    return fDir.path;
  }

  static Future<List<FileNode>> loadAll() async {
    final dir = await _baseDir();
    final file = File('${dir.path}/tree.json');
    if (!await file.exists()) return [];
    try {
      final list = jsonDecode(await file.readAsString()) as List;
      return list
          .map((e) => FileNode.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> saveAll(List<FileNode> nodes) async {
    final dir = await _baseDir();
    final file = File('${dir.path}/tree.json');
    await file.writeAsString(jsonEncode(nodes.map((e) => e.toJson()).toList()));
  }
}

class FileManagerScreen extends StatefulWidget {
  const FileManagerScreen({super.key});

  @override
  State<FileManagerScreen> createState() => _FileManagerScreenState();
}

class _FileManagerScreenState extends State<FileManagerScreen> {
  List<FileNode> _nodes = [];
  String? _currentFolderId;
  String? _selectedId;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await FileNodeStorage.loadAll();
    if (mounted) {
      setState(() {
        _nodes = list;
        _loading = false;
      });
    }
  }

  Future<void> _save() => FileNodeStorage.saveAll(_nodes);

  List<FileNode> get _currentChildren {
    final list =
        _nodes.where((n) => n.parentId == _currentFolderId).toList();
    list.sort((a, b) {
      if (a.isFolder != b.isFolder) return a.isFolder ? -1 : 1;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return list;
  }

  List<FileNode?> get _breadcrumbs {
    final chain = <FileNode?>[];
    String? cur = _currentFolderId;
    while (cur != null) {
      final idx = _nodes.indexWhere((n) => n.id == cur);
      if (idx == -1) break;
      chain.insert(0, _nodes[idx]);
      cur = _nodes[idx].parentId;
    }
    chain.insert(0, null); // Ana klasör
    return chain;
  }

  bool _isDescendant(String potentialParentId, String movingFolderId) {
    String? cur = potentialParentId;
    while (cur != null) {
      if (cur == movingFolderId) return true;
      final idx = _nodes.indexWhere((n) => n.id == cur);
      if (idx == -1) break;
      cur = _nodes[idx].parentId;
    }
    return false;
  }

  Future<void> _moveNode(String nodeId, String? targetFolderId) async {
    final idx = _nodes.indexWhere((n) => n.id == nodeId);
    if (idx == -1) return;
    final node = _nodes[idx];
    if (node.parentId == targetFolderId || node.id == targetFolderId) return;
    if (node.isFolder &&
        targetFolderId != null &&
        _isDescendant(targetFolderId, node.id)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Bir klasör kendi alt klasörüne taşınamaz.')),
      );
      return;
    }

    setState(() {
      node.parentId = targetFolderId;
      node.updatedAt = DateTime.now();
      _selectedId = null;
    });
    await _save();
  }

  Future<void> _createFolder() async {
    final res = await showDialog<FileNode>(
      context: context,
      builder: (_) => _FolderEditDialog(parentId: _currentFolderId),
    );
    if (res == null) return;
    setState(() => _nodes.add(res));
    await _save();
  }

  Future<void> _pickFiles() async {
    try {
      final res = await FilePicker.pickFiles(allowMultiple: true);
      if (res == null) return;
      final blobDir = await FileNodeStorage.storagePath();
      int count = 0;

      for (final pf in res.files) {
        if (pf.path == null) continue;
        final src = File(pf.path!);
        if (!await src.exists()) continue;

        final id = genId();
        final safeName =
            pf.name.replaceAll(RegExp(r'[^\w.\- ()ğüşıöçĞÜŞİÖÇ]'), '_');
        final dest = '$blobDir/${id}_$safeName';
        await src.copy(dest);
        final size = await File(dest).length();

        _nodes.add(FileNode(
          id: id,
          name: pf.name,
          isFolder: false,
          parentId: _currentFolderId,
          path: dest,
          ext: pf.extension ?? '',
          sizeBytes: size,
          updatedAt: DateTime.now(),
        ));
        count++;
      }

      if (count > 0) {
        setState(() {});
        await _save();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('$count dosya eklendi')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Dosya eklenemedi: $e')),
        );
      }
    }
  }

  Future<void> _openNode(FileNode node) async {
    if (node.isFolder) {
      setState(() {
        _currentFolderId = node.id;
        _selectedId = null;
      });
      return;
    }
    if (node.path == null) return;
    final res = await OpenFilex.open(node.path!);
    if (res.type != ResultType.done && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Dosya açılamadı: ${res.message}')),
      );
    }
  }

  Future<void> _renameNode(FileNode node) async {
    final ctrl = TextEditingController(text: node.name);
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(node.isFolder ? 'Klasörü Yeniden Adlandır' : 'Dosyayı Yeniden Adlandır'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: InputDecoration(
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('İptal')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );
    if (name != null && name.isNotEmpty) {
      setState(() => node.name = name);
      await _save();
    }
  }

  Future<void> _deleteNode(FileNode node) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(node.isFolder ? 'Klasörü Sil' : 'Dosyayı Sil'),
        content: Text(node.isFolder
            ? '"${node.name}" ve içindeki tüm öğeler silinecek.'
            : '"${node.name}" silinecek.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Vazgeç')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sil'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    final toRemove = <String>{node.id};
    if (node.isFolder) {
      bool added = true;
      while (added) {
        added = false;
        for (final n in _nodes) {
          if (n.parentId != null &&
              toRemove.contains(n.parentId) &&
              !toRemove.contains(n.id)) {
            toRemove.add(n.id);
            added = true;
          }
        }
      }
    }

    for (final n in _nodes.where((e) => toRemove.contains(e.id))) {
      if (!n.isFolder && n.path != null) {
        try {
          final f = File(n.path!);
          if (await f.exists()) await f.delete();
        } catch (_) {}
      }
    }

    setState(() {
      _nodes.removeWhere((e) => toRemove.contains(e.id));
      if (_selectedId != null && toRemove.contains(_selectedId)) {
        _selectedId = null;
      }
    });
    await _save();
  }

  @override
  Widget build(BuildContext context) {
    final items = _currentChildren;
    final crumbs = _breadcrumbs;

    return PopScope(
      canPop: _currentFolderId == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _currentFolderId != null) {
          final idx = _nodes.indexWhere((n) => n.id == _currentFolderId);
          setState(() {
            _currentFolderId = idx >= 0 ? _nodes[idx].parentId : null;
            _selectedId = null;
          });
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Dosyalar & PDF',
              style: TextStyle(fontWeight: FontWeight.bold)),
          backgroundColor: Colors.transparent,
          actions: [
            IconButton(
              tooltip: 'Yeni Klasör',
              onPressed: _createFolder,
              icon: const Icon(Icons.create_new_folder_rounded),
            ),
            IconButton(
              tooltip: 'Dosya / PDF Ekle',
              onPressed: _pickFiles,
              icon: const Icon(Icons.upload_file_rounded),
            ),
          ],
        ),
        body: Column(
          children: [
            // PC Tarzı Yol Çubuğu (Her klasör adı bir sürükle-bırak hedefidir!)
            Container(
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              alignment: Alignment.centerLeft,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: crumbs.length,
                separatorBuilder: (_, __) => const Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: Colors.grey),
                itemBuilder: (_, i) {
                  final folder = crumbs[i];
                  final isLast = i == crumbs.length - 1;
                  return DragTarget<FileNode>(
                    onAcceptWithDetails: (d) =>
                        _moveNode(d.data.id, folder?.id),
                    builder: (_, candidates, __) {
                      final hovered = candidates.isNotEmpty;
                      return InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () => setState(() {
                          _currentFolderId = folder?.id;
                          _selectedId = null;
                        }),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: hovered
                                ? const Color(0xFF4F46E5)
                                    .withValues(alpha: 0.18)
                                : isLast
                                    ? Colors.white
                                    : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                            border: hovered
                                ? Border.all(
                                    color: const Color(0xFF4F46E5), width: 2)
                                : null,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                folder == null
                                    ? Icons.home_rounded
                                    : Icons.folder_rounded,
                                size: 17,
                                color: hovered
                                    ? const Color(0xFF4F46E5)
                                    : Colors.grey[700],
                              ),
                              const SizedBox(width: 5),
                              Text(
                                folder?.name ?? 'Ana Klasör',
                                style: TextStyle(
                                  fontWeight: isLast || hovered
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Tek tık: Seç • Çift tık: Aç • Basılı tutup klasöre sürükle: Taşı',
                  style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                ),
              ),
            ),

            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : items.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.folder_open_rounded,
                                  size: 68, color: Colors.grey[400]),
                              const SizedBox(height: 12),
                              const Text('Bu klasör boş',
                                  style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold)),
                              const SizedBox(height: 6),
                              const Text(
                                  'Klasör oluştur veya PDF/dosya ekleyip sürükleyerek düzenle.',
                                  style: TextStyle(color: Colors.grey)),
                            ],
                          ),
                        )
                      : GestureDetector(
                          behavior: HitTestBehavior.translucent,
                          onTap: () => setState(() => _selectedId = null),
                          child: GridView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 6, 16, 100),
                            gridDelegate:
                                const SliverGridDelegateWithMaxCrossAxisExtent(
                              maxCrossAxisExtent: 175,
                              mainAxisSpacing: 12,
                              crossAxisSpacing: 12,
                              childAspectRatio: 0.92,
                            ),
                            itemCount: items.length,
                            itemBuilder: (_, i) => _buildNodeTile(items[i]),
                          ),
                        ),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () {
            showModalBottomSheet(
              context: context,
              builder: (ctx) => SafeArea(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ListTile(
                      leading: const Icon(Icons.upload_file_rounded,
                          color: Colors.blue),
                      title: const Text('PDF / Dosya Ekle'),
                      onTap: () {
                        Navigator.pop(ctx);
                        _pickFiles();
                      },
                    ),
                    ListTile(
                      leading: const Icon(Icons.create_new_folder_rounded,
                          color: Colors.orange),
                      title: const Text('Yeni Klasör Oluştur'),
                      onTap: () {
                        Navigator.pop(ctx);
                        _createFolder();
                      },
                    ),
                  ],
                ),
              ),
            );
          },
          icon: const Icon(Icons.add),
          label: const Text('Ekle'),
        ),
      ),
    );
  }

  Widget _buildNodeTile(FileNode node) {
    final isSelected = _selectedId == node.id;
    final color = node.isFolder ? hexColor(node.colorHex) : extColor(node.ext);
    final icon = node.isFolder ? Icons.folder_rounded : extIcon(node.ext);
    final childCount = node.isFolder
        ? _nodes.where((n) => n.parentId == node.id).length
        : 0;

    Widget cardBody(bool hovered) {
      return AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        decoration: BoxDecoration(
          color: hovered
              ? color.withValues(alpha: 0.22)
              : isSelected
                  ? const Color(0xFF4F46E5).withValues(alpha: 0.12)
                  : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: hovered
                ? color
                : isSelected
                    ? const Color(0xFF4F46E5)
                    : Colors.grey.shade200,
            width: hovered || isSelected ? 2.2 : 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: hovered ? 0.12 : 0.04),
              blurRadius: hovered ? 10 : 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Stack(
          children: [
            Positioned(
              top: 2,
              right: 2,
              child: PopupMenuButton<String>(
                padding: EdgeInsets.zero,
                iconSize: 18,
                onSelected: (v) {
                  if (v == 'open') _openNode(node);
                  if (v == 'rename') _renameNode(node);
                  if (v == 'delete') _deleteNode(node);
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'open', child: Text('Aç')),
                  PopupMenuItem(value: 'rename', child: Text('Yeniden Adlandır')),
                  PopupMenuItem(
                    value: 'delete',
                    child: Text('Sil', style: TextStyle(color: Colors.red)),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 20, 10, 10),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 50, color: color),
                  const SizedBox(height: 10),
                  Text(
                    node.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    node.isFolder
                        ? '$childCount öğe'
                        : '${node.ext.toUpperCase()} • ${formatSize(node.sizeBytes)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 10.5, color: Colors.grey[600]),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final draggableTile = LongPressDraggable<FileNode>(
      data: node,
      delay: const Duration(milliseconds: 220),
      feedback: Material(
        color: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(14),
            boxShadow: const [
              BoxShadow(color: Colors.black26, blurRadius: 12),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: Colors.white, size: 22),
              const SizedBox(width: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 160),
                child: Text(
                  node.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      ),
      childWhenDragging: Opacity(opacity: 0.35, child: cardBody(false)),
      child: GestureDetector(
        onTap: () => setState(() => _selectedId = node.id),
        onDoubleTap: () => _openNode(node),
        child: cardBody(false),
      ),
    );

    if (!node.isFolder) return draggableTile;

    return DragTarget<FileNode>(
      onWillAcceptWithDetails: (d) => d.data.id != node.id,
      onAcceptWithDetails: (d) => _moveNode(d.data.id, node.id),
      builder: (_, candidates, __) {
        if (candidates.isNotEmpty) {
          return cardBody(true);
        }
        return draggableTile;
      },
    );
  }
}

class _FolderEditDialog extends StatefulWidget {
  final String? parentId;
  const _FolderEditDialog({this.parentId});

  @override
  State<_FolderEditDialog> createState() => _FolderEditDialogState();
}

class _FolderEditDialogState extends State<_FolderEditDialog> {
  final _ctrl = TextEditingController();
  String _color = kFolderColors[0];

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Yeni Klasör'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _ctrl,
              autofocus: true,
              decoration: InputDecoration(
                labelText: 'Klasör Adı',
                hintText: 'Örn: Vize PDFleri',
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: kFolderColors.map((hex) {
                final c = hexColor(hex);
                final sel = hex == _color;
                return GestureDetector(
                  onTap: () => setState(() => _color = hex),
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: c,
                      shape: BoxShape.circle,
                      border: sel
                          ? Border.all(color: Colors.black87, width: 3)
                          : null,
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context), child: const Text('İptal')),
        FilledButton(
          onPressed: () {
            final name = _ctrl.text.trim();
            if (name.isEmpty) return;
            Navigator.pop(
              context,
              FileNode(
                id: genId(),
                name: name,
                isFolder: true,
                parentId: widget.parentId,
                colorHex: _color,
                updatedAt: DateTime.now(),
              ),
            );
          },
          child: const Text('Oluştur'),
        ),
      ],
    );
  }
}
