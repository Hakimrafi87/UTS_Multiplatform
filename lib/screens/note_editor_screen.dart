import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:typed_data';
import '../models/note.dart';
import '../helpers/file_helper.dart';

// ─────────────────────────────────────────────────────────────────────────────
// NoteEditorScreen — Distraction-free note editor
// ─────────────────────────────────────────────────────────────────────────────
class NoteEditorScreen extends StatefulWidget {
  final Note? note;

  const NoteEditorScreen({super.key, this.note});

  @override
  State<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends State<NoteEditorScreen>
    with SingleTickerProviderStateMixin {
  // ── Text controllers ──────────────────────────────────────────────────────
  late TextEditingController _titleController;
  late TextEditingController _contentController;

  // ── Focus nodes for animated underline ───────────────────────────────────
  final FocusNode _titleFocus = FocusNode();
  final FocusNode _contentFocus = FocusNode();

  // ── Image state ───────────────────────────────────────────────────────────
  late List<int> _imageIndices;
  bool _isLoading = true;
  final ImagePicker _imagePicker = ImagePicker();
  late Note _currentNote;

  // ── Animation for title underline expansion ───────────────────────────────
  late AnimationController _underlineController;
  late Animation<double> _underlineWidth;
  bool _titleFocused = false;

  @override
  void initState() {
    super.initState();
    _currentNote = widget.note ?? _createNewNote();
    _titleController = TextEditingController(text: _currentNote.title);
    _contentController = TextEditingController(text: _currentNote.content);
    _imageIndices = [];

    // Title underline animation
    _underlineController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _underlineWidth = CurvedAnimation(
      parent: _underlineController,
      curve: Curves.easeOut,
    );

    // Listen to title focus changes
    _titleFocus.addListener(() {
      setState(() => _titleFocused = _titleFocus.hasFocus);
      if (_titleFocus.hasFocus) {
        _underlineController.forward();
      } else {
        _underlineController.reverse();
      }
    });

    _loadImages();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    _titleFocus.dispose();
    _contentFocus.dispose();
    _underlineController.dispose();
    super.dispose();
  }

  // ── Load existing images ──────────────────────────────────────────────────
  Future<void> _loadImages() async {
    if (widget.note != null) {
      final indices = await FileHelper.getNoteImageIndices(_currentNote.id);
      setState(() {
        _imageIndices = indices;
        _isLoading = false;
      });
    } else {
      setState(() => _isLoading = false);
    }
  }

  // ── Pick and save image (existing logic preserved) ────────────────────────
  Future<void> _pickAndSaveImage() async {
    try {
      final XFile? pickedFile = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );

      if (pickedFile != null) {
        // Find the first available index
        int targetIndex = 1;
        for (int i = 1; i <= FileHelper.maxImagesPerNote; i++) {
          if (!_imageIndices.contains(i)) {
            targetIndex = i;
            break;
          }
        }

        // Save the note first if it's new
        await FileHelper.saveNote(_currentNote);

        final success = await FileHelper.saveNoteImage(
          _currentNote.id,
          targetIndex,
          pickedFile.path,
        );

        if (success && mounted) {
          setState(() {
            if (!_imageIndices.contains(targetIndex)) {
              _imageIndices.add(targetIndex);
              _imageIndices.sort();
            }
          });
          _showSnack('Gambar berhasil ditambahkan');
        }
      }
    } catch (e) {
      if (mounted) _showSnack('Kesalahan: $e');
    }
  }

  // ── Delete image (existing logic preserved) ───────────────────────────────
  Future<void> _deleteImage(int index) async {
    final confirmed = await _showConfirmDialog(
      title: 'Hapus Gambar',
      message: 'Apakah Anda ingin menghapus gambar ini?',
    );
    if (confirmed == true) {
      final success = await FileHelper.deleteNoteImage(_currentNote.id, index);
      if (success && mounted) {
        setState(() => _imageIndices.remove(index));
        _showSnack('Gambar telah dihapus');
      }
    }
  }

  // ── Save note (existing logic preserved) ─────────────────────────────────
  Future<void> _saveNote() async {
    if (_titleController.text.trim().isEmpty) {
      _showSnack('Silakan masukkan judul catatan');
      return;
    }
    try {
      final noteToSave = _currentNote.copyWith(
        title: _titleController.text.trim(),
        content: _contentController.text,
        lastModified: DateTime.now(),
        imageCount: _imageIndices.isEmpty ? 0 : _imageIndices.last,
      );
      await FileHelper.saveNote(noteToSave);
      if (mounted) {
        Navigator.pop(context, noteToSave);
        _showSnack('Catatan berhasil disimpan');
      }
    } catch (e) {
      if (mounted) _showSnack('Kesalahan: $e');
    }
  }

  // ── Delete note (existing logic preserved) ────────────────────────────────
  Future<void> _deleteNote() async {
    if (widget.note == null) return;
    final confirmed = await _showConfirmDialog(
      title: 'Hapus Catatan',
      message: 'Catatan ini akan dihapus permanen.',
      destructive: true,
    );
    if (confirmed == true) {
      try {
        await FileHelper.deleteNote(_currentNote.id);
        if (mounted) {
          Navigator.pop(context, null);
          _showSnack('Catatan telah dihapus');
        }
      } catch (e) {
        if (mounted) _showSnack('Kesalahan: $e');
      }
    }
  }

  // ── Helpers ───────────────────────────────────────────────────────────────
  Note _createNewNote() {
    return Note(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: '',
      content: '',
      createdAt: DateTime.now(),
      lastModified: DateTime.now(),
    );
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<bool?> _showConfirmDialog({
    required String title,
    required String message,
    bool destructive = false,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          title,
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
        ),
        content: Text(
          message,
          style: GoogleFonts.plusJakartaSans(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Batal', style: GoogleFonts.plusJakartaSans()),
          ),
          FilledButton(
            style: destructive
                ? FilledButton.styleFrom(backgroundColor: Colors.red)
                : null,
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              destructive ? 'Hapus' : 'OK',
              style: GoogleFonts.plusJakartaSans(),
            ),
          ),
        ],
      ),
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = Theme.of(context).colorScheme.primary;
    final bgColor = isDark ? const Color(0xFF1E1E2E) : const Color(0xFFFAFAFA);
    final textColor = isDark ? Colors.white : const Color(0xFF2D2D2D);
    final hintColor = isDark
        ? Colors.white.withOpacity(0.3)
        : const Color(0xFFBDBDBD);
    final isNewNote = widget.note == null;
    final canAddMoreImages = _imageIndices.length < FileHelper.maxImagesPerNote;

    return Scaffold(
      backgroundColor: bgColor,

      // ── Custom AppBar ─────────────────────────────────────────────────────
      appBar: AppBar(
        backgroundColor: bgColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: primaryColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              Icons.arrow_back_rounded,
              color: primaryColor,
              size: 20,
            ),
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          isNewNote ? 'Catatan Baru' : 'Edit Catatan',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            color: textColor,
          ),
        ),
        centerTitle: true,
        actions: [
          // Delete button (only for existing notes)
          if (!isNewNote)
            IconButton(
              icon: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.delete_outline_rounded,
                  color: Colors.red,
                  size: 20,
                ),
              ),
              onPressed: _deleteNote,
            ),
          // Save button
          IconButton(
            icon: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.done_rounded,
                color: primaryColor,
                size: 20,
              ),
            ),
            onPressed: _saveNote,
          ),
          const SizedBox(width: 4),
        ],
      ),

      // ── Editor Body ───────────────────────────────────────────────────────
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Title field with animated underline ───────────────────
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextField(
                        controller: _titleController,
                        focusNode: _titleFocus,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          color: textColor,
                          height: 1.3,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Judul catatan...',
                          hintStyle: GoogleFonts.plusJakartaSans(
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                            color: hintColor,
                          ),
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.zero,
                        ),
                        textInputAction: TextInputAction.next,
                        onSubmitted: (_) => _contentFocus.requestFocus(),
                      ),
                      // Animated underline bar
                      AnimatedBuilder(
                        animation: _underlineWidth,
                        builder: (_, __) => Container(
                          height: 2,
                          margin: const EdgeInsets.only(top: 4),
                          child: Row(
                            children: [
                              // Filled (animated) portion
                              Flexible(
                                flex: (_underlineWidth.value * 100).round(),
                                child: Container(
                                  color: primaryColor,
                                ),
                              ),
                              // Unfilled portion
                              Flexible(
                                flex: 100 -
                                    (_underlineWidth.value * 100).round(),
                                child: Container(
                                  color: primaryColor.withOpacity(0.15),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // ── Content field ─────────────────────────────────────────
                  TextField(
                    controller: _contentController,
                    focusNode: _contentFocus,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 15,
                      fontWeight: FontWeight.w400,
                      color: textColor.withOpacity(0.85),
                      height: 1.7,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Tulis catatanmu di sini...',
                      hintStyle: GoogleFonts.plusJakartaSans(
                        fontSize: 15,
                        color: hintColor,
                        height: 1.7,
                      ),
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.zero,
                    ),
                    maxLines: null,
                    minLines: 8,
                    keyboardType: TextInputType.multiline,
                  ),
                  const SizedBox(height: 24),

                  // ── Images Section ────────────────────────────────────────
                  Row(
                    children: [
                      Icon(
                        Icons.photo_library_outlined,
                        size: 16,
                        color: primaryColor.withOpacity(0.7),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Foto (${_imageIndices.length}/${FileHelper.maxImagesPerNote})',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: primaryColor.withOpacity(0.7),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Image thumbnails + add button
                  SizedBox(
                    height: 110,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        // Existing image thumbnails
                        ..._imageIndices.map((imageIndex) {
                          return FutureBuilder<Uint8List?>(
                            future: FileHelper.getNoteImageBytes(
                              _currentNote.id,
                              imageIndex,
                            ),
                            builder: (context, snapshot) {
                              return _ImageThumbnail(
                                bytes: snapshot.data,
                                isLoading: snapshot.connectionState ==
                                    ConnectionState.waiting,
                                label:
                                    '$imageIndex/${FileHelper.maxImagesPerNote}',
                                onDelete: () => _deleteImage(imageIndex),
                                isDark: isDark,
                              );
                            },
                          );
                        }),

                        // Add photo button chip
                        if (canAddMoreImages)
                          GestureDetector(
                            onTap: _pickAndSaveImage,
                            child: Container(
                              width: 100,
                              height: 100,
                              margin: const EdgeInsets.only(right: 10),
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: primaryColor.withOpacity(0.3),
                                  width: 1.5,
                                  strokeAlign: BorderSide.strokeAlignInside,
                                ),
                                borderRadius: BorderRadius.circular(14),
                                color: primaryColor.withOpacity(0.05),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.add_photo_alternate_outlined,
                                    color: primaryColor,
                                    size: 28,
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Tambah',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                      color: primaryColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                        // Empty state for images
                        if (_imageIndices.isEmpty && !canAddMoreImages)
                          Center(
                            child: Text(
                              'Tidak ada foto',
                              style: GoogleFonts.plusJakartaSans(
                                color: hintColor,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Character counter bar ─────────────────────────────────────────
          _CharacterCounterBar(
            controller: _contentController,
            isDark: isDark,
            primaryColor: primaryColor,
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Image Thumbnail Widget
// ─────────────────────────────────────────────────────────────────────────────
class _ImageThumbnail extends StatelessWidget {
  final Uint8List? bytes;
  final bool isLoading;
  final String label;
  final VoidCallback onDelete;
  final bool isDark;

  const _ImageThumbnail({
    required this.bytes,
    required this.isLoading,
    required this.label,
    required this.onDelete,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final borderColor =
        isDark ? Colors.white.withOpacity(0.1) : Colors.grey.shade200;

    return Container(
      width: 100,
      height: 100,
      margin: const EdgeInsets.only(right: 10),
      child: Stack(
        children: [
          // Image or placeholder
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: isLoading
                ? Container(
                    color: borderColor,
                    child: const Center(
                      child: SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                  )
                : bytes != null
                    ? Image.memory(
                        bytes!,
                        width: 100,
                        height: 100,
                        fit: BoxFit.cover,
                      )
                    : Container(
                        color: borderColor,
                        child: const Icon(Icons.broken_image_outlined),
                      ),
          ),
          // Delete button
          Positioned(
            top: 4,
            right: 4,
            child: GestureDetector(
              onTap: onDelete,
              child: Container(
                width: 24,
                height: 24,
                decoration: const BoxDecoration(
                  color: Colors.red,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.close_rounded,
                  color: Colors.white,
                  size: 14,
                ),
              ),
            ),
          ),
          // Index label
          Positioned(
            bottom: 4,
            left: 4,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                label,
                style: const TextStyle(color: Colors.white, fontSize: 10),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Character Counter Bar (bottom of editor)
// ─────────────────────────────────────────────────────────────────────────────
class _CharacterCounterBar extends StatefulWidget {
  final TextEditingController controller;
  final bool isDark;
  final Color primaryColor;

  const _CharacterCounterBar({
    required this.controller,
    required this.isDark,
    required this.primaryColor,
  });

  @override
  State<_CharacterCounterBar> createState() => _CharacterCounterBarState();
}

class _CharacterCounterBarState extends State<_CharacterCounterBar> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_rebuild);
  }

  void _rebuild() => setState(() {});

  @override
  void dispose() {
    widget.controller.removeListener(_rebuild);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final charCount = widget.controller.text.length;
    final borderColor = widget.isDark
        ? Colors.white.withOpacity(0.06)
        : Colors.grey.shade200;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: borderColor, width: 1)),
      ),
      child: Row(
        children: [
          Icon(
            Icons.text_fields_rounded,
            size: 14,
            color: widget.primaryColor.withOpacity(0.5),
          ),
          const SizedBox(width: 6),
          Text(
            '$charCount karakter',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: widget.isDark
                  ? Colors.white.withOpacity(0.35)
                  : const Color(0xFFBDBDBD),
            ),
          ),
          const Spacer(),
          Text(
            '${widget.controller.text.split(' ').where((w) => w.isNotEmpty).length} kata',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: widget.isDark
                  ? Colors.white.withOpacity(0.35)
                  : const Color(0xFFBDBDBD),
            ),
          ),
        ],
      ),
    );
  }
}
