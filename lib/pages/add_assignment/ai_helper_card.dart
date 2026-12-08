part of '../add_assignment_page.dart';

// Jimmy AI helper card (shown above the reflection).
// Logic lives in _askJimmyAi() and lib/data/ai_helper.dart.

extension _AddAssignmentAiCard on _AddAssignmentPageState {
  static const List<String> _aiHeadings = [
    'What this assignment wants',
    'Checklist',
    'Ideas to get you started',
    'Example answer',
    'Your next step',
    'Think about this for your reflection',
  ];

  Widget _buildJimmyAiCard() {
    final int savedProgress = _originalProgress.round();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _AddAssignmentPageState.softYellow,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFF2D675), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ---------- HEADER ----------
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                padding: const EdgeInsets.all(4),
                decoration: const ShapeDecoration(
                  color: _AddAssignmentPageState.yellowColor,
                  shape: HexagonBorder(),
                ),
                child: Image.asset('assets/images/bee.png'),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Jimmy AI helper',
                      style: GoogleFonts.fredoka(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: _AddAssignmentPageState.darkColor,
                      ),
                    ),
                    const Text(
                      'Explains your assignment, gives clues and an example answer. '
                      '1 use per progress update.',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: _AddAssignmentPageState.greyText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // ---------- ACTION / STATUS ----------
          if (!widget.isEditMode)
            _aiNote(
              Icons.info_outline,
              'Save this assignment first. When you update the progress, '
              'Jimmy AI can explain the requirement for you.',
            )
          else if (_aiLoading)
            Row(
              children: [
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: _AddAssignmentPageState.darkColor,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _aiText.isEmpty
                        ? 'Jimmy is reading your requirement...'
                        : 'Jimmy is writing...',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: _AddAssignmentPageState.darkColor,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: _cancelJimmyAi,
                  icon: const Icon(Icons.close_rounded, size: 16),
                  label: const Text('Cancel'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _AddAssignmentPageState.darkColor,
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: jimmyCardBorder, width: 1.5),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    textStyle: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            )
          else if (_aiAvailable)
            Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ElevatedButton.icon(
                  onPressed: _askJimmyAi,
                  icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                  label: const Text('Explain my assignment'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _AddAssignmentPageState.darkColor,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 14,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    textStyle: const TextStyle(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  'Uses your requirement from Step 1 and your '
                  'saved progress ($savedProgress%).',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: _AddAssignmentPageState.greyText,
                  ),
                ),
              ],
            )
          else
            _aiNote(
              Icons.check_circle_outline,
              'You used Jimmy AI at $savedProgress%. '
              'Save a new progress to ask again.',
            ),

          if (widget.isEditMode && _aiLoading) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                'Sorry for the wait! 🐝 Jimmy AI is free to use, so it can be '
                'a little slow when many students are using it. This usually '
                'takes 10–30 seconds. Please keep this page open, or press Cancel to stop.',
                style: TextStyle(
                  fontSize: 12,
                  height: 1.4,
                  color: _AddAssignmentPageState.greyText,
                ),
              ),
            ),
          ],

          if (_aiError != null) ...[
            const SizedBox(height: 10),
            Text(
              _aiError!,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFFB42318),
              ),
            ),
          ],

          // ---------- LAST ANSWER ----------
          if (_aiText.isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: jimmyCardBorder),
              ),
              child: SelectableText.rich(
                TextSpan(children: _aiSpans(_aiText)),
                style: const TextStyle(
                  fontSize: 13.5,
                  height: 1.5,
                  color: _AddAssignmentPageState.darkColor,
                ),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'AI can make mistakes. Always check the brief from your '
              'lecturer. Write your reflection in your own words.',
              style: TextStyle(
                fontSize: 11,
                color: _AddAssignmentPageState.greyText,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _aiNote(IconData icon, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: _AddAssignmentPageState.greyText),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 12.5,
              color: _AddAssignmentPageState.darkColor,
            ),
          ),
        ),
      ],
    );
  }

  /// Bolds the four section headings in the AI answer.
  List<TextSpan> _aiSpans(String text) {
    final List<String> lines = text.split('\n');
    final List<TextSpan> spans = [];

    for (int i = 0; i < lines.length; i++) {
      final String line = lines[i];
      final String clean = line.trim().replaceAll(RegExp(r':$'), '');
      final bool heading = _aiHeadings.any(
        (h) => h.toLowerCase() == clean.toLowerCase(),
      );

      spans.add(
        TextSpan(
          text: i == lines.length - 1 ? line : '$line\n',
          style: heading
              ? GoogleFonts.fredoka(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: _AddAssignmentPageState.darkColor,
                )
              : null,
        ),
      );
    }

    return spans;
  }
}
