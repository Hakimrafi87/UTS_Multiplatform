import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/note.dart';
import '../helpers/file_helper.dart';

// ─── Pastel palette for note cards ───────────────────────────────────────────
// Each note gets a deterministic color based on its id hash so the color
// stays stable across hot reloads and rebuilds.
const List<Color> _pastelPalette = [
  Color(0xFFFFD6D6), // rose
  Color(0xFFFFE4C4), // bisque
  Color(0xFFFFF3CC), // lemon
  Color(0xFFD4F1D4), // mint
  Color(0xFFCCE8FF), // sky
  Color(0xFFE8D5FF), // lavender
  Color(0xFFFFD6F0), // pink
  Color(0xFFD6F4FF), // aqua
];

const List<Color> _pastelPaletteDark = [
  Color(0xFF4A2F2F),
  Color(0xFF4A3A2A),
  Color(0xFF3D3A20),
  Color(0xFF1E3A1E),
  Color(0xFF1E2D3D),
  Color(0xFF2E1E4A),
  Color(0xFF4A1E38),
  Color(0xFF1E3A40),
];

Color _cardColor(String id, bool isDark) {
  final idx = id.hashCode.abs() % _pastelPalette.length;
  return isDark ? _pastelPaletteDark[idx] : _pastelPalette[idx];
}

// ─── Helper: format relative date ────────────────────────────────────────────
String _formatDate(DateTime dt) {
  final now = DateTime.now();
  final diff = now.difference(dt);
  if (diff.inSeconds < 60) return 'Baru saja';
  if (diff.inMinutes < 60) return '${diff.inMinutes} menit lalu';
  if (diff.inHours < 24) return '${diff.inHours} jam lalu';
  if (diff.inDays < 7) return '${diff.inDays} hari lalu';
  return '${dt.day}/${dt.month}/${dt.year}';
}

// ─── NoteCard Widget ──────────────────────────────────────────────────────────
class NoteCard extends StatefulWidget {
  final Note note;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const NoteCard({
    super.key,
    required this.note,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  State<NoteCard> createState() => _NoteCardState();
}

class _NoteCardState extends State<NoteCard> {
  Uint8List? _thumbnailBytes;
  bool _imageLoaded = false;

  @override
  void initState() {
    super.initState();
    _loadThumbnail();
  }

  @override
  void didUpdateWidget(covariant NoteCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Reload thumbnail if the note changed
    if (oldWidget.note.id != widget.note.id ||
        oldWidget.note.imageCount != widget.note.imageCount) {
      _imageLoaded = false;
      _loadThumbnail();
    }
  }

  Future<void> _loadThumbnail() async {
    if (widget.note.imageCount <= 0) {
      setState(() {
        _thumbnailBytes = null;
        _imageLoaded = true;
      });
      return;
    }

    // Find the first available image
    final indices = await FileHelper.getNoteImageIndices(widget.note.id);
    if (indices.isNotEmpty && mounted) {
      final bytes = await FileHelper.getNoteImageBytes(
        widget.note.id,
        indices.first,
      );
      if (mounted) {
        setState(() {
          _thumbnailBytes = bytes;
          _imageLoaded = true;
        });
      }
    } else if (mounted) {
      setState(() => _imageLoaded = true);
    }
  }

  void _showOptions(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => _NoteOptionsSheet(
        note: widget.note,
        isDark: isDark,
        onEdit: () {
          Navigator.pop(context);
          widget.onEdit();
        },
        onDelete: () {
          Navigator.pop(context);
          widget.onDelete();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = _cardColor(widget.note.id, isDark);
    final textColor = isDark ? Colors.white.withOpacity(0.9) : const Color(0xFF2D2D2D);
    final subColor = isDark ? Colors.white.withOpacity(0.5) : const Color(0xFF757575);

    return Hero(
      tag: 'note_${widget.note.id}',
      child: GestureDetector(
        onTap: widget.onTap,
        onLongPress: () => _showOptions(context),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(isDark ? 0.3 : 0.08),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Title ────────────────────────────────────────────────────
              if (widget.note.title.isNotEmpty)
                Text(
                  widget.note.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: textColor,
                    height: 1.3,
                  ),
                ),
              if (widget.note.title.isNotEmpty && widget.note.content.isNotEmpty)
                const SizedBox(height: 6),

              // ── Content preview ──────────────────────────────────────────
              if (widget.note.content.isNotEmpty)
                Text(
                  widget.note.content,
                  maxLines: _thumbnailBytes != null ? 2 : 5,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    fontWeight: FontWeight.w400,
                    color: subColor,
                    height: 1.5,
                  ),
                ),

              // ── Image thumbnail preview ──────────────────────────────────
              if (_thumbnailBytes != null) ...[
                const SizedBox(height: 8),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: SizedBox(
                      width: double.infinity,
                      child: Image.memory(
                        _thumbnailBytes!,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                ),
              ] else if (!_imageLoaded && widget.note.imageCount > 0) ...[
                const SizedBox(height: 8),
                Expanded(
                  child: Center(
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: subColor.withOpacity(0.5),
                      ),
                    ),
                  ),
                ),
              ] else ...[
                const Spacer(),
              ],

              const SizedBox(height: 8),

              // ── Footer row ───────────────────────────────────────────────
              Row(
                children: [
                  // Date chip
                  Expanded(
                    child: Text(
                      _formatDate(widget.note.lastModified),
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: subColor,
                      ),
                    ),
                  ),
                  // Image count chip (only shown if images exist)
                  if (widget.note.imageCount > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.image_outlined,
                            size: 12,
                            color: subColor,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            '${widget.note.imageCount}/${FileHelper.maxImagesPerNote}',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11,
                              color: subColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Bottom Sheet for note options ───────────────────────────────────────────
class _NoteOptionsSheet extends StatelessWidget {
  final Note note;
  final bool isDark;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _NoteOptionsSheet({
    required this.note,
    required this.isDark,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = isDark ? const Color(0xFF2A2A3E) : Colors.white;
    return Container(
      margin: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle bar
          Container(
            margin: const EdgeInsets.only(top: 10, bottom: 6),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.withOpacity(0.3),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          // Note title preview
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Text(
              note.title.isEmpty ? 'Catatan' : note.title,
              style: GoogleFonts.plusJakartaSans(
                fontWeight: FontWeight.w600,
                fontSize: 16,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const Divider(height: 1, indent: 20, endIndent: 20),
          // Edit option
          ListTile(
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFF5C6BC0).withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.edit_outlined, color: Color(0xFF5C6BC0), size: 20),
            ),
            title: Text(
              'Edit Catatan',
              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w500),
            ),
            onTap: onEdit,
          ),
          // Delete option
          ListTile(
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
            ),
            title: Text(
              'Hapus Catatan',
              style: GoogleFonts.plusJakartaSans(
                fontWeight: FontWeight.w500,
                color: Colors.red,
              ),
            ),
            onTap: onDelete,
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}
