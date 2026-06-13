import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// ─── Empty State Widget ───────────────────────────────────────────────────────
// Shown on the home screen when there are no notes yet.
class EmptyState extends StatefulWidget {
  final VoidCallback onCreateNote;

  const EmptyState({super.key, required this.onCreateNote});

  @override
  State<EmptyState> createState() => _EmptyStateState();
}

class _EmptyStateState extends State<EmptyState>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnim;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _scaleAnim = CurvedAnimation(parent: _controller, curve: Curves.elasticOut);
    _fadeAnim = CurvedAnimation(parent: _controller, curve: Curves.easeIn);
    // Start animation after first frame
    WidgetsBinding.instance.addPostFrameCallback((_) => _controller.forward());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = const Color(0xFF5C6BC0);
    final illustrationBg = isDark
        ? const Color(0xFF2A2A3E)
        : const Color(0xFFE8EAF6);

    return Center(
      child: FadeTransition(
        opacity: _fadeAnim,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // ── Illustration circle ──────────────────────────────────────
              ScaleTransition(
                scale: _scaleAnim,
                child: Container(
                  width: 140,
                  height: 140,
                  decoration: BoxDecoration(
                    color: illustrationBg,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: CustomPaint(
                      size: const Size(72, 72),
                      painter: _NotebookPainter(
                        primaryColor: primaryColor,
                        isDark: isDark,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 28),

              // ── Heading ─────────────────────────────────────────────────
              Text(
                'Belum ada catatan',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: isDark ? Colors.white : const Color(0xFF2D2D2D),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),

              // ── Subtitle ─────────────────────────────────────────────────
              Text(
                'Mulai tulis pikiran, ide, atau\ncatatan penting kamu di sini.',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                  color: isDark
                      ? Colors.white.withOpacity(0.5)
                      : const Color(0xFF9E9E9E),
                  height: 1.6,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),

              // ── CTA Button ───────────────────────────────────────────────
              FilledButton.icon(
                onPressed: widget.onCreateNote,
                style: FilledButton.styleFrom(
                  backgroundColor: primaryColor,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 28,
                    vertical: 14,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.add, size: 20),
                label: Text(
                  'Buat Catatan Pertama',
                  style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Custom Notebook Illustration Painter ─────────────────────────────────────
class _NotebookPainter extends CustomPainter {
  final Color primaryColor;
  final bool isDark;

  const _NotebookPainter({required this.primaryColor, required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final pagePaint = Paint()
      ..color = isDark ? const Color(0xFF3A3A5C) : Colors.white
      ..style = PaintingStyle.fill;

    final coverPaint = Paint()
      ..color = primaryColor
      ..style = PaintingStyle.fill;

    final linePaint = Paint()
      ..color = primaryColor.withOpacity(0.3)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    final spiralPaint = Paint()
      ..color = primaryColor.withOpacity(0.7)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final w = size.width;
    final h = size.height;

    // Draw book cover (slightly offset)
    final coverRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.08, h * 0.06, w * 0.82, h * 0.88),
      const Radius.circular(6),
    );
    canvas.drawRRect(coverRect, coverPaint);

    // Draw page (on top of cover)
    final pageRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.16, h * 0.02, w * 0.76, h * 0.90),
      const Radius.circular(4),
    );
    canvas.drawRRect(pageRect, pagePaint);

    // Draw horizontal lines on page
    for (int i = 0; i < 4; i++) {
      final y = h * (0.28 + i * 0.16);
      canvas.drawLine(
        Offset(w * 0.26, y),
        Offset(w * 0.82, y),
        linePaint,
      );
    }

    // Draw spiral dots along left edge of page
    for (int i = 0; i < 5; i++) {
      final y = h * (0.16 + i * 0.18);
      canvas.drawCircle(Offset(w * 0.19, y), 3, spiralPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
