part of '../add_assignment_page.dart';

// Reflection, evidence link and action buttons.

extension _AddAssignmentReflection on _AddAssignmentPageState {
  // =========================================================
  // REFLECTION
  // =========================================================

  Widget _buildReflectionSection() {
    final bool isRequired =
        _reflectionRequired;

    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,

      children: [
        Row(
          children: [
            const Text(
              'Reflection',
              style: TextStyle(
                fontSize: 14,
                fontWeight:
                    FontWeight.w700,
                color: _AddAssignmentPageState.darkColor,
              ),
            ),

            const SizedBox(
              width: 8,
            ),

            Container(
              padding:
                  const EdgeInsets.symmetric(
                horizontal: 9,
                vertical: 3,
              ),
              decoration:
                  BoxDecoration(
                color: isRequired
                    ? const Color(
                        0xFFFFE2E2,
                      )
                    : const Color(
                        0xFFF0F0F0,
                      ),
                borderRadius:
                    BorderRadius.circular(
                  20,
                ),
              ),
              child: Text(
                isRequired
                    ? 'Required: progress changed'
                    : 'Optional',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight:
                      FontWeight.w700,
                  color: isRequired
                      ? const Color(
                          0xFFB42318,
                        )
                      : _AddAssignmentPageState.greyText,
                ),
              ),
            ),
          ],
        ),

        const SizedBox(
          height: 6,
        ),

        const Text(
          'In 1–3 sentences: what did you finish, and what is next?',
          style: TextStyle(
            color: _AddAssignmentPageState.greyText,
            fontSize: 12,
          ),
        ),

        const SizedBox(
          height: 10,
        ),

        TextField(
          controller:
              _reflectionController,

          maxLines:
              4,

          decoration:
              InputDecoration(
            hintText:
                'Example: Finished the introduction. Next I will start the methodology.',

            helperText: isRequired
                ? 'At least ${PointRules.minReflectionLength} characters'
                : null,
            hintStyle:
                const TextStyle(
              color:
                  Color(0xFF98A2B3),
            ),

            filled:
                true,

            fillColor:
                const Color(
              0xFFFFFCF0,
            ),

            border:
                OutlineInputBorder(
              borderRadius:
                  BorderRadius.circular(
                14,
              ),
              borderSide:
                  const BorderSide(
                color:
                    Color(0xFFEDE7D3),
              ),
            ),

            enabledBorder:
                OutlineInputBorder(
              borderRadius:
                  BorderRadius.circular(
                14,
              ),
              borderSide: BorderSide(
                color: isRequired
                    ? const Color(
                        0xFFF4A9A9,
                      )
                    : const Color(
                        0xFFEDE7D3,
                      ),
              ),
            ),

            focusedBorder:
                OutlineInputBorder(
              borderRadius:
                  BorderRadius.circular(
                14,
              ),
              borderSide:
                  const BorderSide(
                color:
                    _AddAssignmentPageState.yellowColor,
                width: 2,
              ),
            ),
          ),
        ),
      ],
    );
  }

  // =========================================================
  // EVIDENCE LINK (link only)
  // =========================================================

  Widget _buildEvidenceLinkSection() {
    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,

      children: [
        Row(
          children: [
            const Text(
              'Evidence link',
              style: TextStyle(
                fontSize: 14,
                fontWeight:
                    FontWeight.w700,
                color: _AddAssignmentPageState.darkColor,
              ),
            ),

            const SizedBox(
              width: 8,
            ),

            Container(
              padding:
                  const EdgeInsets.symmetric(
                horizontal: 9,
                vertical: 3,
              ),
              decoration:
                  BoxDecoration(
                color:
                    const Color(
                  0xFFF0F0F0,
                ),
                borderRadius:
                    BorderRadius.circular(
                  20,
                ),
              ),
              child: const Text(
                'Optional',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight:
                      FontWeight.w700,
                  color: _AddAssignmentPageState.greyText,
                ),
              ),
            ),
          ],
        ),

        const SizedBox(
          height: 6,
        ),

        const Text(
          'Paste a link that shows your work. It must start with https://',
          style: TextStyle(
            color: _AddAssignmentPageState.greyText,
            fontSize: 12,
          ),
        ),

        const SizedBox(
          height: 8,
        ),

        // Examples of accepted links
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final String name in const [
              'Google Drive',
              'Google Docs',
              'Figma',
              'GitHub',
              'Canva',
            ])
              Container(
                padding:
                    const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 4,
                ),
                decoration:
                    BoxDecoration(
                  color: const Color(
                    0xFFF8F6EE,
                  ),
                  borderRadius:
                      BorderRadius.circular(
                    20,
                  ),
                ),
                child: Text(
                  name,
                  style:
                      const TextStyle(
                    fontSize: 11,
                    color: _AddAssignmentPageState.greyText,
                    fontWeight:
                        FontWeight.w600,
                  ),
                ),
              ),
          ],
        ),

        const SizedBox(
          height: 10,
        ),

        TextField(
          controller:
              _evidenceLinkController,

          keyboardType:
              TextInputType.url,

          decoration:
              InputDecoration(
            hintText:
                'https://docs.google.com/...',

            hintStyle:
                const TextStyle(
              color:
                  Color(0xFF98A2B3),
            ),

            prefixIcon:
                const Icon(
              Icons.link_outlined,
              color: _AddAssignmentPageState.greyText,
            ),

            filled:
                true,

            fillColor:
                const Color(
              0xFFFFFCF0,
            ),

            border:
                OutlineInputBorder(
              borderRadius:
                  BorderRadius.circular(
                14,
              ),
              borderSide:
                  const BorderSide(
                color:
                    Color(0xFFEDE7D3),
              ),
            ),

            enabledBorder:
                OutlineInputBorder(
              borderRadius:
                  BorderRadius.circular(
                14,
              ),
              borderSide:
                  const BorderSide(
                color:
                    Color(0xFFEDE7D3),
              ),
            ),

            focusedBorder:
                OutlineInputBorder(
              borderRadius:
                  BorderRadius.circular(
                14,
              ),
              borderSide:
                  const BorderSide(
                color:
                    _AddAssignmentPageState.yellowColor,
                width: 2,
              ),
            ),
          ),
        ),
      ],
    );
  }

  // =========================================================
  // BUTTONS
  // =========================================================

  Widget _buildActionButtons() {
    return Container(
      width:
          double.infinity,

      padding:
          const EdgeInsets.all(
        18,
      ),

      decoration:
          jimmyCardDecoration(),

      child: LayoutBuilder(
        builder: (
          context,
          constraints,
        ) {
          final bool small =
              constraints.maxWidth <
                  520;

          final Widget cancel =
              OutlinedButton(
            onPressed:
                _isSaving
                    ? null
                    : () {
                        Navigator.pop(
                          context,
                        );
                      },

            style:
                OutlinedButton.styleFrom(
              foregroundColor:
                  _AddAssignmentPageState.darkColor,
              side: const BorderSide(color: jimmyCardBorder, width: 1.5),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              padding:
                  const EdgeInsets.symmetric(
                horizontal: 24,
                vertical: 17,
              ),
            ),

            child:
                const Text(
              'Cancel',
            ),
          );

          final Widget save =
              ElevatedButton.icon(
            onPressed:
                _isSaving
                    ? null
                    : _saveAssignment,

            icon:
                const Icon(
              Icons.check_rounded,
            ),

            label:
                Text(
              widget.isEditMode
                  ? 'Save Update'
                  : 'Save Assignment',
              style:
                  const TextStyle(
                fontWeight:
                    FontWeight.w800,
              ),
            ),

            style:
                ElevatedButton.styleFrom(
              backgroundColor:
                  _AddAssignmentPageState.yellowColor,
              foregroundColor:
                  _AddAssignmentPageState.darkColor,
              elevation: 0,
              padding:
                  const EdgeInsets.symmetric(
                horizontal: 28,
                vertical: 17,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: const BorderSide(color: _AddAssignmentPageState.darkColor, width: 1.5),
              ),
            ),
          );

          if (small) {
            return Column(
              crossAxisAlignment:
                  CrossAxisAlignment
                      .stretch,
              children: [
                save,

                const SizedBox(
                  height: 10,
                ),

                cancel,
              ],
            );
          }

          return Row(
            children: [
              const Expanded(
                child: Text(
                  'Check your details, then save.',
                  style: TextStyle(
                    color: _AddAssignmentPageState.greyText,
                    fontSize: 13,
                  ),
                ),
              ),

              cancel,

              const SizedBox(
                width: 12,
              ),

              save,
            ],
          );
        },
      ),
    );
  }
}
