part of '../add_assignment_page.dart';

// Form layout: step sections, page header, section card, label and text field.

extension _AddAssignmentForm on _AddAssignmentPageState {
  // =========================================================
  // FORM CONTENT (step-by-step sections)
  // =========================================================
  //
  // The form is split into 5 clear steps so students know
  // exactly what to fill in:
  //   1. Assignment details
  //   2. Dates
  //   3. Priority
  //   4. Progress (+ points preview)
  //   5. Reflection & evidence
  // =========================================================

  Widget _buildFormContent(
    String pageTitle,
  ) {
    return SingleChildScrollView(
      padding:
          const EdgeInsets.symmetric(
        horizontal: 20,
        vertical: 30,
      ),

      child: Center(
        child: ConstrainedBox(
          constraints:
              const BoxConstraints(
            maxWidth: 900,
          ),

          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,

            children: [
              _buildPageHeader(
                pageTitle,
              ),

              const SizedBox(
                height: 22,
              ),

              // ---------- STEP 1 ----------
              _sectionCard(
                step: 1,
                emoji: '📝',
                title:
                    'Assignment details',
                subtitle:
                    'What is this assignment and which course is it for?',
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    LayoutBuilder(
                      builder: (
                        context,
                        constraints,
                      ) {
                        final Widget name =
                            Column(
                          crossAxisAlignment:
                              CrossAxisAlignment
                                  .start,
                          children: [
                            _buildLabel(
                              'Assignment name',
                              isRequired: true,
                            ),

                            const SizedBox(
                              height: 8,
                            ),

                            _buildTextField(
                              controller:
                                  _assignmentNameController,
                              hint:
                                  'Example: FYP Chapter 2',
                              icon: Icons
                                  .assignment_outlined,
                            ),
                          ],
                        );

                        final Widget course =
                            Column(
                          crossAxisAlignment:
                              CrossAxisAlignment
                                  .start,
                          children: [
                            _buildLabel(
                              'Course code',
                              isRequired: true,
                            ),

                            const SizedBox(
                              height: 8,
                            ),

                            _buildTextField(
                              controller:
                                  _courseCodeController,
                              hint:
                                  'Example: SSK4999',
                              icon: Icons
                                  .school_outlined,
                            ),
                          ],
                        );

                        if (constraints.maxWidth >
                            600) {
                          return Row(
                            crossAxisAlignment:
                                CrossAxisAlignment
                                    .start,
                            children: [
                              Expanded(
                                flex: 3,
                                child: name,
                              ),

                              const SizedBox(
                                width: 16,
                              ),

                              Expanded(
                                flex: 2,
                                child: course,
                              ),
                            ],
                          );
                        }

                        return Column(
                          children: [
                            name,

                            const SizedBox(
                              height: 18,
                            ),

                            course,
                          ],
                        );
                      },
                    ),

                    const SizedBox(
                      height: 18,
                    ),

                    _buildLabel(
                      'Additional info',
                      isOptional: true,
                    ),

                    const SizedBox(
                      height: 8,
                    ),

                    _buildTextField(
                      controller:
                          _infoController,
                      hint:
                          'Notes, lecturer instructions, group members...',
                      icon: Icons
                          .notes_outlined,
                      maxLines: 3,
                    ),

                    const SizedBox(
                      height: 18,
                    ),

                    _buildLabel(
                      'Assignment requirement',
                      isOptional: true,
                    ),

                    const SizedBox(
                      height: 6,
                    ),

                    const Text(
                      'Paste the brief from your lecturer. '
                      'Jimmy AI 🐝 uses it to explain what the assignment wants.',
                      style: TextStyle(
                        color: _AddAssignmentPageState.greyText,
                        fontSize: 12,
                      ),
                    ),

                    const SizedBox(
                      height: 8,
                    ),

                    _buildTextField(
                      controller:
                          _requirementController,
                      hint:
                          'Example: Write a 1500-word report on... Include an introduction, ...',
                      icon: Icons
                          .assignment_outlined,
                      maxLines: 6,
                    ),
                  ],
                ),
              ),

              const SizedBox(
                height: 18,
              ),

              // ---------- STEP 2 ----------
              _sectionCard(
                step: 2,
                emoji: '📅',
                title: 'Dates',
                subtitle:
                    'When is it due, and when do you plan to finish it?',
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    LayoutBuilder(
                      builder: (
                        context,
                        constraints,
                      ) {
                        final Widget deadline =
                            _buildDateSection(
                          title: 'Deadline',
                          helper:
                              'The official due date from your lecturer.',
                          value: _deadline,
                          icon: Icons
                              .calendar_month_outlined,
                          onTap:
                              _pickDeadline,
                        );

                        final Widget estimated =
                            _buildDateSection(
                          title:
                              'Planned finish date',
                          helper:
                              'Your own target. Must be on or before the deadline.',
                          value:
                              _estimatedCompletionDate,
                          icon: Icons
                              .event_available_outlined,
                          onTap:
                              _pickEstimatedCompletionDate,
                        );

                        if (constraints.maxWidth >
                            600) {
                          return Row(
                            crossAxisAlignment:
                                CrossAxisAlignment
                                    .start,
                            children: [
                              Expanded(
                                child: deadline,
                              ),

                              const SizedBox(
                                width: 16,
                              ),

                              Expanded(
                                child: estimated,
                              ),
                            ],
                          );
                        }

                        return Column(
                          children: [
                            deadline,

                            const SizedBox(
                              height: 18,
                            ),

                            estimated,
                          ],
                        );
                      },
                    ),

                    // Note when the deadline is extended
                    _buildDeadlineBonusNote(),
                  ],
                ),
              ),

              const SizedBox(
                height: 18,
              ),

              // ---------- STEP 3 ----------
              _sectionCard(
                step: 3,
                emoji: '🚩',
                title: 'Priority',
                subtitle:
                    'How urgent or important is this assignment?',
                child:
                    _buildPrioritySection(),
              ),

              const SizedBox(
                height: 18,
              ),

              // ---------- STEP 4 ----------
              _sectionCard(
                step: 4,
                emoji: '📈',
                title: 'Progress',
                subtitle:
                    'Drag the slider to show how much you have done. '
                    'Reaching a new level earns points.',
                child:
                    _buildProgressSection(),
              ),

              const SizedBox(
                height: 18,
              ),

              // ---------- STEP 5 ----------
              _sectionCard(
                step: 5,
                emoji: '✍️',
                title:
                    'Reflection & evidence',
                subtitle: widget.isEditMode
                    ? 'Describe what you did in this update and link to your work.'
                    : 'Optional now. A reflection is required when you mark it 100%.',
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    _buildJimmyAiCard(),

                    const SizedBox(
                      height: 20,
                    ),

                    _buildReflectionSection(),

                    const SizedBox(
                      height: 24,
                    ),

                    _buildEvidenceLinkSection(),
                  ],
                ),
              ),

              const SizedBox(
                height: 24,
              ),

              _buildActionButtons(),

              const SizedBox(
                height: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // =========================================================
  // PAGE HEADER
  // =========================================================

  Widget _buildPageHeader(
    String pageTitle,
  ) {
    final Map<String, dynamic> data =
        widget.initialData ?? {};

    final String courseCode =
        (data['courseCode'] ?? '')
            .toString();

    final String status =
        (data['status'] ?? 'Pending')
            .toString();

    final Widget text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 6,
          ),
          decoration: BoxDecoration(
            color: _AddAssignmentPageState.yellowColor.withValues(
              alpha: 0.1,
            ),
            borderRadius: BorderRadius.circular(
              20,
            ),
            border: Border.all(
              color: _AddAssignmentPageState.yellowColor.withValues(
                alpha: 0.4,
              ),
            ),
          ),
          child: Text(
            widget.isEditMode
                ? '✏️ Keep buzzing on this task'
                : '📝 A new task for your hive',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ),

        const SizedBox(
          height: 14,
        ),

        Text(
          pageTitle,
          style: GoogleFonts.fredoka(
            fontSize: 34,
            fontWeight: FontWeight.w700,
            height: 1.1,
            color: Colors.white,
          ),
        ),

        const SizedBox(
          height: 8,
        ),

        Text(
          widget.isEditMode
              ? 'Update your progress, then add a short reflection and a link to your work.'
              : 'Fill in the 5 steps below. It only takes a minute.',
          style: const TextStyle(
            fontSize: 15,
            height: 1.5,
            color: Color(0xFFD4D7E0),
          ),
        ),

        const SizedBox(
          height: 16,
        ),

        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (widget.isEditMode &&
                courseCode.isNotEmpty)
              _headerChip(
                courseCode,
                _AddAssignmentPageState.yellowColor,
              ),
            if (widget.isEditMode)
              _headerChip(
                '$status • ${_originalProgress.round()}% saved',
                Colors.white,
              ),
            _headerChip(
              '* Required field',
              Colors.white,
              textColor: const Color(
                0xFFB42318,
              ),
            ),
          ],
        ),
      ],
    );

    // Dark hive banner (same style as the Dashboard hero).
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(
          28,
        ),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF232838),
            Color(0xFF12141D),
          ],
        ),
      ),
      child: Stack(
        children: [
          const Positioned.fill(
            child: CustomPaint(
              painter: HoneycombPainter(),
            ),
          ),

          LayoutBuilder(
            builder: (
              context,
              constraints,
            ) {
              final bool small =
                  constraints.maxWidth < 560;

              return Padding(
                padding: EdgeInsets.all(
                  small ? 22 : 30,
                ),
                child: small
                    ? text
                    : Row(
                        children: [
                          Expanded(
                            child: text,
                          ),

                          const SizedBox(
                            width: 20,
                          ),

                          // Floating emoji bee tile
                          FloatingBee(
                            child: Container(
                              width: 92,
                              height: 92,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: _AddAssignmentPageState.yellowColor,
                                borderRadius: BorderRadius.circular(
                                  26,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: _AddAssignmentPageState.yellowColor
                                        .withValues(
                                      alpha: 0.35,
                                    ),
                                    blurRadius: 24,
                                    spreadRadius: 2,
                                  ),
                                ],
                              ),
                              child: Text(
                                widget.isEditMode
                                    ? '✏️'
                                    : '🐝',
                                style: const TextStyle(
                                  fontSize: 46,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _headerChip(
    String text,
    Color color, {
    Color textColor = _AddAssignmentPageState.darkColor,
  }) {
    return Container(
      padding:
          const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 6,
      ),
      decoration:
          BoxDecoration(
        color: color,
        borderRadius:
            BorderRadius.circular(
          20,
        ),
        ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight:
              FontWeight.w700,
          color: textColor,
        ),
      ),
    );
  }

  // =========================================================
  // SECTION CARD (one step)
  // =========================================================

  Widget _sectionCard({
    required int step,
    required String emoji,
    required String title,
    required String subtitle,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(
        26,
      ),
      decoration: jimmyCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Emoji tile with a small step number
              SizedBox(
                width: 54,
                height: 54,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: _AddAssignmentPageState.softYellow,
                        borderRadius: BorderRadius.circular(
                          15,
                        ),
                        border: Border.all(
                          color: jimmyCardBorder,
                          width: 1.5,
                        ),
                      ),
                      child: Text(
                        emoji,
                        style: const TextStyle(
                          fontSize: 23,
                        ),
                      ),
                    ),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Container(
                        width: 22,
                        height: 22,
                        alignment: Alignment.center,
                        decoration: ShapeDecoration(color: _AddAssignmentPageState.darkColor, shape: HexagonBorder(side: BorderSide(
                            color: Colors.white,
                            width: 2,
                          )),),
                        child: Text(
                          '$step',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: _AddAssignmentPageState.yellowColor,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(
                width: 14,
              ),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'STEP $step OF 5',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1,
                        color: Color(0xFFC98B1C),
                      ),
                    ),

                    const SizedBox(
                      height: 2,
                    ),

                    Text(
                      title,
                      style: GoogleFonts.fredoka(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: _AddAssignmentPageState.darkColor,
                        height: 1.15,
                      ),
                    ),

                    const SizedBox(
                      height: 3,
                    ),

                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 13,
                        color: _AddAssignmentPageState.greyText,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(
            height: 22,
          ),

          child,
        ],
      ),
    );
  }

  // =========================================================
  // LABEL
  // =========================================================

  Widget _buildLabel(
    String text, {
    bool isRequired = false,
    bool isOptional = false,
  }) {
    return Text.rich(
      TextSpan(
        text: text,
        style:
            const TextStyle(
          fontSize: 14,
          fontWeight:
              FontWeight.w700,
          color: _AddAssignmentPageState.darkColor,
        ),
        children: [
          if (isRequired)
            const TextSpan(
              text: ' *',
              style: TextStyle(
                color:
                    Color(0xFFB42318),
              ),
            ),

          if (isOptional)
            const TextSpan(
              text: '  (optional)',
              style: TextStyle(
                fontSize: 12,
                fontWeight:
                    FontWeight.w500,
                color: _AddAssignmentPageState.greyText,
              ),
            ),
        ],
      ),
    );
  }

  // =========================================================
  // TEXT FIELD
  // =========================================================

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    int maxLines = 1,
  }) {
    return TextField(
      controller:
          controller,

      maxLines:
          maxLines,

      decoration:
          InputDecoration(
        hintText:
            hint,

        hintStyle:
            const TextStyle(
          color:
              Color(0xFF98A2B3),
        ),

        prefixIcon:
            Icon(
          icon,
          color:
              _AddAssignmentPageState.greyText,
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
              color: jimmyCardBorder,
              width: 1.5,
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
              color: jimmyCardBorder,
              width: 1.5,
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

            width:
                2,
          ),
        ),
      ),
    );
  }
}
