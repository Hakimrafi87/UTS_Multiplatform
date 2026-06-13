import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'models/note.dart';
import 'helpers/file_helper.dart';
import 'screens/note_editor_screen.dart';
import 'widgets/note_card.dart';
import 'widgets/empty_state.dart';
import 'widgets/search_bar_widget.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(statusBarColor: Colors.transparent),
  );
  runApp(const MyApp());
}

// ─────────────────────────────────────────────────────────────────────────────
// App Root — configures light & dark ThemeData
// ─────────────────────────────────────────────────────────────────────────────
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Shared text theme using Plus Jakarta Sans
    final textTheme = GoogleFonts.plusJakartaSansTextTheme();

    return MaterialApp(
      title: 'Catatan',
      debugShowCheckedModeBanner: false,

      // ── Light Theme ──────────────────────────────────────────────────────
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF5C6BC0),
          brightness: Brightness.light,
          primary: const Color(0xFF5C6BC0),
          surface: const Color(0xFFFAFAFA),
          surfaceContainerHighest: const Color(0xFFE8EAF6),
        ),
        scaffoldBackgroundColor: const Color(0xFFFAFAFA),
        textTheme: textTheme,
        appBarTheme: AppBarTheme(
          backgroundColor: const Color(0xFFFAFAFA),
          elevation: 0,
          scrolledUnderElevation: 0,
          systemOverlayStyle: SystemUiOverlayStyle.dark,
          titleTextStyle: GoogleFonts.plusJakartaSans(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF2D2D2D),
          ),
        ),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: Color(0xFF5C6BC0),
          foregroundColor: Colors.white,
          elevation: 4,
          shape: CircleBorder(),
        ),
        snackBarTheme: SnackBarThemeData(
          backgroundColor: const Color(0xFF2D2D2D),
          contentTextStyle: GoogleFonts.plusJakartaSans(color: Colors.white),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),

      // ── Dark Theme ───────────────────────────────────────────────────────
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF5C6BC0),
          brightness: Brightness.dark,
          primary: const Color(0xFF7986CB),
          surface: const Color(0xFF1E1E2E),
          surfaceContainerHighest: const Color(0xFF2A2A3E),
        ),
        scaffoldBackgroundColor: const Color(0xFF1E1E2E),
        textTheme: GoogleFonts.plusJakartaSansTextTheme(
          ThemeData(brightness: Brightness.dark).textTheme,
        ),
        appBarTheme: AppBarTheme(
          backgroundColor: const Color(0xFF1E1E2E),
          elevation: 0,
          scrolledUnderElevation: 0,
          systemOverlayStyle: SystemUiOverlayStyle.light,
          titleTextStyle: GoogleFonts.plusJakartaSans(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: Color(0xFF7986CB),
          foregroundColor: Colors.white,
          elevation: 4,
          shape: CircleBorder(),
        ),
        snackBarTheme: SnackBarThemeData(
          backgroundColor: const Color(0xFF2A2A3E),
          contentTextStyle: GoogleFonts.plusJakartaSans(color: Colors.white),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),

      themeMode: ThemeMode.system,
      home: const NotesListScreen(),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Notes List Screen
// ─────────────────────────────────────────────────────────────────────────────
class NotesListScreen extends StatefulWidget {
  const NotesListScreen({super.key});

  @override
  State<NotesListScreen> createState() => _NotesListScreenState();
}

class _NotesListScreenState extends State<NotesListScreen>
    with TickerProviderStateMixin {
  // ── State ─────────────────────────────────────────────────────────────────
  List<Note> _allNotes = [];
  List<Note> _filteredNotes = [];
  bool _isLoading = true;

  // ── Controllers ───────────────────────────────────────────────────────────
  final TextEditingController _searchController = TextEditingController();
  late AnimationController _fabController;
  late AnimationController _listController;
  late Animation<double> _fabRotation;

  @override
  void initState() {
    super.initState();

    // FAB rotation animation (0° → 45° when pressed)
    _fabController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    );
    _fabRotation = Tween<double>(begin: 0, end: 0.125).animate(
      CurvedAnimation(parent: _fabController, curve: Curves.easeInOut),
    );

    // Staggered list fade-in animation
    _listController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _loadNotes();
  }

  @override
  void dispose() {
    _fabController.dispose();
    _listController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  // ── Data loading ──────────────────────────────────────────────────────────
  Future<void> _loadNotes() async {
    setState(() => _isLoading = true);
    final loaded = await FileHelper.loadAllNotes();
    setState(() {
      _allNotes = loaded;
      _applySearch(_searchController.text);
      _isLoading = false;
    });
    // Trigger staggered list animation after load
    _listController.forward(from: 0);
  }

  void _applySearch(String query) {
    final q = query.toLowerCase().trim();
    setState(() {
      _filteredNotes = q.isEmpty
          ? List.from(_allNotes)
          : _allNotes.where((n) {
              return n.title.toLowerCase().contains(q) ||
                  n.content.toLowerCase().contains(q);
            }).toList();
    });
  }

  // ── Navigation ────────────────────────────────────────────────────────────
  Future<void> _openEditor({Note? note}) async {
    // Animate FAB then navigate
    _fabController.forward();
    final result = await Navigator.push<Note?>(
      context,
      PageRouteBuilder(
        pageBuilder: (_, animation, secondaryAnimation) =>
            NoteEditorScreen(note: note),
        transitionsBuilder: (_, animation, __, child) {
          return FadeTransition(
            opacity: CurvedAnimation(parent: animation, curve: Curves.easeIn),
            child: child,
          );
        },
        transitionDuration: const Duration(milliseconds: 300),
      ),
    );
    _fabController.reverse();
    if (result != null) _loadNotes();
  }

  Future<void> _deleteNote(Note note) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Hapus Catatan',
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
        ),
        content: Text(
          'Catatan ini akan dihapus permanen.',
          style: GoogleFonts.plusJakartaSans(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Batal', style: GoogleFonts.plusJakartaSans()),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: Text('Hapus', style: GoogleFonts.plusJakartaSans()),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await FileHelper.deleteNote(note.id);
      _loadNotes();
    }
  }

  // ── Greeting helper ───────────────────────────────────────────────────────
  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Selamat Pagi';
    if (hour < 17) return 'Selamat Siang';
    if (hour < 20) return 'Selamat Sore';
    return 'Selamat Malam';
  }

  String _formattedDate() {
    const days = [
      'Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'
    ];
    const months = [
      'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
      'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'
    ];
    final now = DateTime.now();
    // weekday: 1=Mon … 7=Sun
    return '${days[now.weekday - 1]}, ${now.day} ${months[now.month - 1]} ${now.year}';
  }

  // ── Build ─────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = Theme.of(context).colorScheme.primary;
    final headerTextColor = isDark ? Colors.white : const Color(0xFF2D2D2D);
    final subTextColor = isDark
        ? Colors.white.withOpacity(0.5)
        : const Color(0xFF9E9E9E);

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // ── Greeting Header ─────────────────────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Greeting line
                              RichText(
                                text: TextSpan(
                                  children: [
                                    TextSpan(
                                      text: '${_greeting()}, ',
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 22,
                                        fontWeight: FontWeight.w700,
                                        color: headerTextColor,
                                      ),
                                    ),
                                    TextSpan(
                                      text: 'Rafi 👋',
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 22,
                                        fontWeight: FontWeight.w700,
                                        color: primaryColor,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 4),
                              // Date subtitle
                              Text(
                                _formattedDate(),
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w400,
                                  color: subTextColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Note count badge
                        if (_allNotes.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: primaryColor.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              '${_allNotes.length} catatan',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: primaryColor,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // ── Search Bar ─────────────────────────────────────────
                    NoteSearchBar(
                      controller: _searchController,
                      onChanged: _applySearch,
                    ),
                    const SizedBox(height: 20),

                    // ── Section label ──────────────────────────────────────
                    if (_allNotes.isNotEmpty)
                      Text(
                        _searchController.text.isEmpty
                            ? 'Semua Catatan'
                            : '${_filteredNotes.length} hasil ditemukan',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: subTextColor,
                          letterSpacing: 0.5,
                        ),
                      ),
                    if (_allNotes.isNotEmpty) const SizedBox(height: 12),
                  ],
                ),
              ),
            ),

            // ── Content: Loading / Empty / Grid ────────────────────────────
            if (_isLoading)
              const SliverFillRemaining(
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_allNotes.isEmpty)
              SliverFillRemaining(
                child: EmptyState(onCreateNote: () => _openEditor()),
              )
            else if (_filteredNotes.isEmpty)
              SliverFillRemaining(
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.search_off_rounded,
                        size: 60,
                        color: subTextColor,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Tidak ada catatan ditemukan',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 16,
                          color: subTextColor,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              // ── Notes Staggered Grid ─────────────────────────────────────
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                sliver: SliverGrid(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final note = _filteredNotes[index];

                      // Staggered entrance animation per card
                      final itemAnim = Tween<double>(begin: 0, end: 1).animate(
                        CurvedAnimation(
                          parent: _listController,
                          curve: Interval(
                            (index / _filteredNotes.length).clamp(0.0, 0.8),
                            1.0,
                            curve: Curves.easeOutCubic,
                          ),
                        ),
                      );

                      return AnimatedBuilder(
                        animation: itemAnim,
                        builder: (_, child) => Transform.translate(
                          offset: Offset(0, 30 * (1 - itemAnim.value)),
                          child: Opacity(
                            opacity: itemAnim.value.clamp(0.0, 1.0),
                            child: child,
                          ),
                        ),
                        child: NoteCard(
                          note: note,
                          onTap: () => _openEditor(note: note),
                          onEdit: () => _openEditor(note: note),
                          onDelete: () => _deleteNote(note),
                        ),
                      );
                    },
                    childCount: _filteredNotes.length,
                  ),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    // Variable aspect ratio gives a staggered/masonry feel
                    childAspectRatio: 0.85,
                  ),
                ),
              ),
          ],
        ),
      ),

      // ── Floating Action Button ─────────────────────────────────────────────
      floatingActionButton: AnimatedBuilder(
        animation: _fabRotation,
        builder: (_, child) => Transform.rotate(
          angle: _fabRotation.value * 2 * 3.14159,
          child: child,
        ),
        child: FloatingActionButton(
          heroTag: 'main_fab',
          onPressed: () => _openEditor(),
          tooltip: 'Catatan Baru',
          child: const Icon(Icons.add_rounded, size: 28),
        ),
      ),
    );
  }
}
