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

    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [
        Text(
          pageTitle,
          style:
              const TextStyle(
            fontSize: 32,
            fontWeight:
                FontWeight.w800,
            color: _AddAssignmentPageState.darkColor,
          ),
        ),

        const SizedBox(
          height: 6,
        ),

        Text(
          widget.isEditMode
              ? 'Update your progress, then add a short reflection and a link to your work.'
              : 'Fill in the 5 steps below. It only takes a minute.',
          style:
              const TextStyle(
            color: _AddAssignmentPageState.greyText,
            fontSize: 15,
            height: 1.4,
          ),
        ),

        const SizedBox(
          height: 14,
        ),

        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (widget.isEditMode &&
                courseCode.isNotEmpty)
              _headerChip(
                courseCode,
                _AddAssignmentPageState.softYellow,
              ),

            if (widget.isEditMode)
              _headerChip(
                '$status • ${_originalProgress.round()}% saved',
                Colors.white,
              ),

            _headerChip(
              '* Required field',
              Colors.white,
              textColor:
                  const Color(
                0xFFB42318,
              ),
            ),
          ],
        ),
      ],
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
        border: Border.all(
          color:
              const Color(
            0xFFEDE7D3,
          ),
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
      width:
          double.infinity,

      padding:
          const EdgeInsets.all(
        26,
      ),

      decoration:
          BoxDecoration(
        color: _AddAssignmentPageState.cardColor,

        borderRadius:
            BorderRadius.circular(
          22,
        ),

        boxShadow: [
          BoxShadow(
            color:
                Colors.black
                    .withValues(
              alpha: 0.04,
            ),
            blurRadius: 15,
            offset:
                const Offset(
              0,
              5,
            ),
          ),
        ],
      ),

      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              Container(
                width: 46,
                height: 46,
                alignment:
                    Alignment.center,
                decoration:
                    BoxDecoration(
                  color: _AddAssignmentPageState.softYellow,
                  borderRadius:
                      BorderRadius.circular(
                    14,
                  ),
                ),
                child: Text(
                  emoji,
                  style:
                      const TextStyle(
                    fontSize: 21,
                  ),
                ),
              ),

              const SizedBox(
                width: 14,
              ),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment
                          .start,
                  children: [
                    Text(
                      'STEP $step',
                      style:
                          const TextStyle(
                        fontSize: 11,
                        fontWeight:
                            FontWeight.w800,
                        letterSpacing: 0.8,
                        color: _AddAssignmentPageState.greyText,
                      ),
                    ),

                    const SizedBox(
                      height: 2,
                    ),

                    Text(
                      title,
                      style:
                          const TextStyle(
                        fontSize: 19,
                        fontWeight:
                            FontWeight.w800,
                        color: _AddAssignmentPageState.darkColor,
                      ),
                    ),

                    const SizedBox(
                      height: 3,
                    ),

                    Text(
                      subtitle,
                      style:
                          const TextStyle(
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

            width:
                2,
          ),
        ),
      ),
    );
  }
}
