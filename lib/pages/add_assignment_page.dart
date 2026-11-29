import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../data/level_rules.dart';
import '../data/points_rules.dart';
import '../data/user_stats.dart';
import '../widgets/jimmy_top_bar.dart';
import '../widgets/level_widgets.dart';
import '../widgets/points_info_dialog.dart';

class AddAssignmentPage extends StatefulWidget {
  final String? assignmentId;
  final Map<String, dynamic>? initialData;

  const AddAssignmentPage({
    super.key,
    this.assignmentId,
    this.initialData,
  });

  bool get isEditMode => assignmentId != null;

  @override
  State<AddAssignmentPage> createState() =>
      _AddAssignmentPageState();
}

class _AddAssignmentPageState extends State<AddAssignmentPage> {
  // =========================================================
  // CONTROLLERS
  // =========================================================

  final TextEditingController _assignmentNameController =
      TextEditingController();

  final TextEditingController _courseCodeController =
      TextEditingController();

  final TextEditingController _infoController =
      TextEditingController();

  final TextEditingController _reflectionController =
      TextEditingController();

  final TextEditingController _evidenceLinkController =
      TextEditingController();

  // =========================================================
  // STATE
  // =========================================================

  DateTime? _deadline;
  DateTime? _estimatedCompletionDate;

  double _progress = 0;
  double _originalProgress = 0;

  String _priority = 'Medium';

  bool _isSaving = false;
  String _savingStatus = '';

  // =========================================================
  // POINTS (lib/data/points_rules.dart)
  // =========================================================
  //
  // Read from the assignment in edit mode. Used for the live
  // points preview under the slider. The real points are
  // calculated again from the latest Firestore data on save.

  List<int> _rewardedLevels = [];

  bool _completionRewarded = false;

  DateTime? _originalDeadline;

  // =========================================================
  // COLORS
  // =========================================================

  static const Color backgroundColor =
      Color.fromARGB(255, 255, 237, 182);

  static const Color cardColor = Colors.white;

  static const Color darkColor =
      Color(0xFF161925);

  static const Color greyText =
      Color(0xFF667085);

  static const Color yellowColor =
      Color.fromARGB(255, 255, 219, 56);

  static const Color softYellow =
      Color.fromARGB(255, 255, 247, 214);

  // =========================================================
  // INIT
  // =========================================================

  @override
  void initState() {
    super.initState();

    if (widget.isEditMode &&
        widget.initialData != null) {
      final data = widget.initialData!;

      _assignmentNameController.text =
          (data['title'] ?? '').toString();

      _courseCodeController.text =
          (data['courseCode'] ?? '').toString();

      _infoController.text =
          (data['info'] ?? '').toString();

      _priority =
          (data['priority'] ?? 'Medium').toString();

      final dynamic progress =
          data['progress'];

      if (progress is num) {
        _progress =
            progress.toDouble();

        _originalProgress =
            progress.toDouble();
      }

      final dynamic deadline =
          data['deadline'];

      if (deadline is Timestamp) {
        _deadline =
            deadline.toDate();
      }

      final dynamic estimated =
          data['estimatedCompletionDate'];

      if (estimated is Timestamp) {
        _estimatedCompletionDate =
            estimated.toDate();
      }

      // Points data
      _rewardedLevels =
          readRewardedLevels(
        data['rewardedLevels'],
      );

      _completionRewarded =
          data['completionRewarded'] ==
              true;

      final dynamic originalDeadline =
          data['originalDeadline'];

      if (originalDeadline is Timestamp) {
        _originalDeadline =
            originalDeadline.toDate();
      } else {
        // Older assignments: lock the current deadline
        // as the original one.
        _originalDeadline =
            _deadline;
      }

      // =====================================================
      // NEW UPDATE MUST START EMPTY
      // =====================================================

      _reflectionController.clear();
      _evidenceLinkController.clear();
    }
  }

  @override
  void dispose() {
    _assignmentNameController.dispose();
    _courseCodeController.dispose();
    _infoController.dispose();
    _reflectionController.dispose();
    _evidenceLinkController.dispose();

    super.dispose();
  }

  // =========================================================
  // HELPERS
  // =========================================================

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
      ),
    );
  }

  void _setSavingStatus(String value) {
    if (!mounted) return;

    setState(() {
      _savingStatus = value;
    });
  }

  String _formatDate(DateTime? date) {
    if (date == null) {
      return 'Select date';
    }

    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  // =========================================================
  // POINTS HELPERS
  // =========================================================

  PointsResult _previewPoints() {
    return calculatePointRewards(
      progress:
          _progress.round(),
      alreadyRewardedLevels:
          _rewardedLevels,
      alreadyCompletionRewarded:
          _completionRewarded,
      isNewAssignment:
          !widget.isEditMode,
      deadline:
          _deadline,
      originalDeadline:
          _originalDeadline,
    );
  }

  /// Current total points of the user (for "Level up!").
  Future<int> _readUserPoints(
    String uid,
  ) async {
    try {
      final DocumentSnapshot<
              Map<String, dynamic>>
          userDoc =
          await FirebaseFirestore.instance
              .collection(
                'users',
              )
              .doc(
                uid,
              )
              .get();

      final dynamic value =
          userDoc.data()?['points'];

      return value is num
          ? value.toInt()
          : 0;
    } catch (_) {
      return 0;
    }
  }

  /// Shows "Level up!" if these points move the user
  /// to a higher level.
  Future<void> _showLevelUpIfNeeded({
    required int pointsBefore,
    required int pointsAdded,
  }) async {
    if (pointsAdded <= 0 ||
        !mounted) {
      return;
    }

    final LevelInfo before =
        levelForPoints(
      pointsBefore,
    );

    final LevelInfo after =
        levelForPoints(
      pointsBefore + pointsAdded,
    );

    if (after.current.level >
        before.current.level) {
      await showLevelUpDialog(
        context,
        after.current,
      );
    }
  }

  /// Adds points + point history to the same batch as the
  /// assignment save, so everything is saved together.
  void _addPointsToBatch({
    required WriteBatch batch,
    required String uid,
    required String assignmentId,
    required String assignmentTitle,
    required PointsResult result,
  }) {
    if (!result.hasRewards) {
      return;
    }

    final DocumentReference<
            Map<String, dynamic>>
        userReference =
        FirebaseFirestore.instance
            .collection(
              'users',
            )
            .doc(
              uid,
            );

    // Total points on the user document.
    batch.set(
      userReference,
      {
        'points':
            FieldValue.increment(
          result.total,
        ),
      },
      SetOptions(
        merge: true,
      ),
    );

    // One history record per reward.
    for (final PointReward reward
        in result.rewards) {
      final Map<String, dynamic> history = {
        'points':
            reward.points,

        'reason':
            reward.label,

        'type':
            reward.type,

        'assignmentId':
            assignmentId,

        'assignmentTitle':
            assignmentTitle,

        'userId':
            uid,

        'createdAt':
            FieldValue
                .serverTimestamp(),
      };

      if (reward.level != null) {
        history['level'] =
            reward.level;
      }

      batch.set(
        userReference
            .collection(
              'pointHistory',
            )
            .doc(),
        history,
      );
    }
  }

  bool _isValidEvidenceLink(
    String link,
  ) {
    if (link.isEmpty) {
      return true;
    }

    final Uri? uri =
        Uri.tryParse(link);

    if (uri == null) {
      return false;
    }

    return uri.scheme == 'http' ||
        uri.scheme == 'https';
  }

  // =========================================================
  // DEADLINE
  // =========================================================

  Future<void> _pickDeadline() async {
    if (_isSaving) return;

    final DateTime today =
        DateTime.now();

    final DateTime firstDate =
        widget.isEditMode
            ? DateTime(2020)
            : today;

    DateTime initialDate =
        _deadline ?? today;

    if (initialDate.isBefore(firstDate)) {
      initialDate = firstDate;
    }

    final DateTime? selected =
        await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: DateTime(2035),
    );

    if (selected == null) {
      return;
    }

    setState(() {
      _deadline =
          selected;

      if (_estimatedCompletionDate != null &&
          _estimatedCompletionDate!
              .isAfter(selected)) {
        _estimatedCompletionDate =
            null;
      }
    });
  }

  // =========================================================
  // ESTIMATED COMPLETION
  // =========================================================

  Future<void>
      _pickEstimatedCompletionDate() async {
    if (_isSaving) return;

    if (_deadline == null) {
      _showMessage(
        'Please select the deadline first.',
      );
      return;
    }

    final DateTime today =
        DateTime.now();

    final DateTime firstDate =
        widget.isEditMode
            ? DateTime(2020)
            : today;

    DateTime initialDate =
        _estimatedCompletionDate ??
            today;

    if (initialDate.isBefore(firstDate)) {
      initialDate =
          firstDate;
    }

    if (initialDate.isAfter(_deadline!)) {
      initialDate =
          _deadline!;
    }

    final DateTime? selected =
        await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: _deadline!,
    );

    if (selected == null) {
      return;
    }

    setState(() {
      _estimatedCompletionDate =
          selected;
    });
  }

  // =========================================================
  // SAVE
  // =========================================================

  Future<void> _saveAssignment() async {
    if (_isSaving) {
      return;
    }

    final String assignmentName =
        _assignmentNameController
            .text
            .trim();

    final String courseCode =
        _courseCodeController
            .text
            .trim();

    final String info =
        _infoController
            .text
            .trim();

    final String reflection =
        _reflectionController
            .text
            .trim();

    final String evidenceLink =
        _evidenceLinkController
            .text
            .trim();

    // =====================================================
    // VALIDATION
    // =====================================================

    if (assignmentName.isEmpty) {
      _showMessage(
        'Please enter assignment name.',
      );
      return;
    }

    if (courseCode.isEmpty) {
      _showMessage(
        'Please enter course code.',
      );
      return;
    }

    if (_deadline == null) {
      _showMessage(
        'Please select a deadline.',
      );
      return;
    }

    if (_estimatedCompletionDate == null) {
      _showMessage(
        'Please select an estimated completion date.',
      );
      return;
    }

    if (_estimatedCompletionDate!
        .isAfter(_deadline!)) {
      _showMessage(
        'Estimated completion date cannot be after the deadline.',
      );
      return;
    }

    if (!_isValidEvidenceLink(
      evidenceLink,
    )) {
      _showMessage(
        'Evidence link must start with http:// or https://',
      );
      return;
    }

    if (_progress >= 100 &&
        reflection.isEmpty) {
      _showMessage(
        'Please write a reflection before completing this assignment.',
      );
      return;
    }

    final User? currentUser =
        FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      _showMessage(
        'Please login before saving.',
      );
      return;
    }

    String status =
        'Pending';

    if (_progress >= 100) {
      status =
          'Completed';
    } else if (_progress > 0) {
      status =
          'In Progress';
    }

    try {
      setState(() {
        _isSaving =
            true;

        _savingStatus =
            'Saving update...';
      });

      final CollectionReference<
              Map<String, dynamic>>
          assignmentCollection =
          FirebaseFirestore
              .instance
              .collection(
            'assignments',
          );

      // =====================================================
      // EDIT MODE
      // =====================================================

      if (widget.isEditMode) {
        final String assignmentId =
            widget.assignmentId!;

        final DocumentReference<
                Map<String, dynamic>>
            assignmentReference =
            assignmentCollection.doc(
          assignmentId,
        );

        final DocumentReference<
                Map<String, dynamic>>
            updateReference =
            assignmentReference
                .collection(
              'updates',
            )
                .doc();

        final bool wasCompleted =
            widget.initialData?['status'] ==
                'Completed';

        // =================================================
        // POINTS: read the LATEST assignment data first,
        // so points can never be given twice.
        // =================================================

        _setSavingStatus(
          'Checking points...',
        );

        final DocumentSnapshot<
                Map<String, dynamic>>
            latestSnapshot =
            await assignmentReference
                .get();

        final Map<String, dynamic>
            latestData =
            latestSnapshot.data() ??
                {};

        DateTime? originalDeadline;

        bool saveOriginalDeadline =
            false;

        if (latestData[
                'originalDeadline']
            is Timestamp) {
          originalDeadline =
              (latestData['originalDeadline']
                      as Timestamp)
                  .toDate();
        } else if (latestData[
                'deadline']
            is Timestamp) {
          // Older assignment: lock the deadline it had
          // before this edit as the original deadline.
          originalDeadline =
              (latestData['deadline']
                      as Timestamp)
                  .toDate();

          saveOriginalDeadline =
              true;
        }

        final PointsResult pointsResult =
            calculatePointRewards(
          progress:
              _progress.round(),
          alreadyRewardedLevels:
              readRewardedLevels(
            latestData[
                'rewardedLevels'],
          ),
          alreadyCompletionRewarded:
              latestData[
                      'completionRewarded'] ==
                  true,
          isNewAssignment:
              false,
          deadline:
              _deadline,
          originalDeadline:
              originalDeadline,
        );

        _setSavingStatus(
          'Saving update...',
        );

        final WriteBatch batch =
            FirebaseFirestore
                .instance
                .batch();

        final Map<String, dynamic>
            assignmentData = {
          'title':
              assignmentName,

          'courseCode':
              courseCode,

          'info':
              info,

          'deadline':
              Timestamp.fromDate(
            _deadline!,
          ),

          'estimatedCompletionDate':
              Timestamp.fromDate(
            _estimatedCompletionDate!,
          ),

          'priority':
              _priority,

          'progress':
              _progress.round(),

          'status':
              status,

          // Latest update only.
          'reflection':
              reflection,

          // Latest evidence link only.
          'evidenceLink':
              evidenceLink,

          'updatedAt':
              FieldValue.serverTimestamp(),

          // Points tracking (anti-cheat)
          'rewardedLevels':
              pointsResult.rewardedLevels,

          'completionRewarded':
              pointsResult.completionRewarded,
        };

        if (pointsResult.hasRewards) {
          assignmentData[
                  'pointsEarned'] =
              FieldValue.increment(
            pointsResult.total,
          );
        }

        if (saveOriginalDeadline &&
            originalDeadline != null) {
          assignmentData[
                  'originalDeadline'] =
              Timestamp.fromDate(
            originalDeadline,
          );
        }

        if (_progress >= 100 &&
            !wasCompleted) {
          assignmentData[
                  'completedAt'] =
              FieldValue
                  .serverTimestamp();
        }

        if (_progress < 100 &&
            wasCompleted) {
          assignmentData[
                  'completedAt'] =
              FieldValue.delete();
        }

        batch.update(
          assignmentReference,
          assignmentData,
        );

        // ===================================================
        // SAVE HISTORY
        // ===================================================

        batch.set(
          updateReference,
          {
            'progress':
                _progress.round(),

            'previousProgress':
                _originalProgress.round(),

            'status':
                status,

            'reflection':
                reflection,

            'evidenceLink':
                evidenceLink,

            'updateType':
                'Progress Update',

            'pointsEarned':
                pointsResult.total,

            'updatedAt':
                FieldValue
                    .serverTimestamp(),

            'userId':
                currentUser.uid,
          },
        );

        _addPointsToBatch(
          batch: batch,
          uid: currentUser.uid,
          assignmentId: assignmentId,
          assignmentTitle: assignmentName,
          result: pointsResult,
        );

        // STREAK: today counts as an active day only if the
        // progress really went UP.
        final int previousSavedProgress =
            latestData['progress'] is num
                ? (latestData['progress'] as num)
                    .toInt()
                : _originalProgress.round();

        if (_progress.round() >
            previousSavedProgress) {
          addActivityDayToBatch(
            batch,
            currentUser.uid,
          );
        }

        // LEVEL: remember points before saving.
        final int pointsBefore =
            await _readUserPoints(
          currentUser.uid,
        );

        await batch.commit();

        // "Level up!" dialog (before closing the page).
        await _showLevelUpIfNeeded(
          pointsBefore: pointsBefore,
          pointsAdded: pointsResult.total,
        );

        // Recalculate statistics, weekly goal and streak
        // (runs in the background).
        refreshUserStats();

        _setSavingStatus(
          'Update saved!',
        );

        if (!mounted) return;

        ScaffoldMessenger.of(context)
            .showSnackBar(
          SnackBar(
            content: Text(
              pointsResult.hasRewards
                  ? 'Progress updated! +${pointsResult.total} points earned 🎉'
                  : 'Progress updated successfully!',
            ),
          ),
        );

        Navigator.pop(
          context,
          true,
        );

        return;
      }

      // =====================================================
      // ADD MODE
      // =====================================================

      final DocumentReference<
              Map<String, dynamic>>
          assignmentReference =
          assignmentCollection.doc();

      final DocumentReference<
              Map<String, dynamic>>
          updateReference =
          assignmentReference
              .collection(
            'updates',
          )
              .doc();

      final WriteBatch batch =
          FirebaseFirestore
              .instance
              .batch();

      // POINTS for a new assignment
      // (create + any levels reached already).
      final PointsResult pointsResult =
          calculatePointRewards(
        progress:
            _progress.round(),
        alreadyRewardedLevels:
            const [],
        alreadyCompletionRewarded:
            false,
        isNewAssignment:
            true,
        deadline:
            _deadline,
        originalDeadline:
            _deadline,
      );

      final Map<String, dynamic>
          assignmentData = {
        'userId':
            currentUser.uid,

        'title':
            assignmentName,

        'courseCode':
            courseCode,

        'info':
            info,

        'deadline':
            Timestamp.fromDate(
          _deadline!,
        ),

        'estimatedCompletionDate':
            Timestamp.fromDate(
          _estimatedCompletionDate!,
        ),

        'priority':
            _priority,

        'progress':
            _progress.round(),

        'status':
            status,

        'reflection':
            reflection,

        'evidenceLink':
            evidenceLink,

        'createdAt':
            FieldValue.serverTimestamp(),

        'updatedAt':
            FieldValue.serverTimestamp(),

        // Points tracking (anti-cheat)
        'originalDeadline':
            Timestamp.fromDate(
          _deadline!,
        ),

        'rewardedLevels':
            pointsResult.rewardedLevels,

        'completionRewarded':
            pointsResult.completionRewarded,

        'pointsEarned':
            pointsResult.total,
      };

      if (_progress >= 100) {
        assignmentData[
                'completedAt'] =
            FieldValue
                .serverTimestamp();
      }

      batch.set(
        assignmentReference,
        assignmentData,
      );

      batch.set(
        updateReference,
        {
          'progress':
              _progress.round(),

          'previousProgress':
              0,

          'status':
              status,

          'reflection':
              reflection,

          'evidenceLink':
              evidenceLink,

          'updateType':
              'Assignment Created',

          'pointsEarned':
              pointsResult.total,

          'updatedAt':
              FieldValue.serverTimestamp(),

          'userId':
              currentUser.uid,
        },
      );

      _addPointsToBatch(
        batch: batch,
        uid: currentUser.uid,
        assignmentId: assignmentReference.id,
        assignmentTitle: assignmentName,
        result: pointsResult,
      );

      // STREAK: creating with progress already above 0%
      // counts as making progress today.
      if (_progress.round() > 0) {
        addActivityDayToBatch(
          batch,
          currentUser.uid,
        );
      }

      // LEVEL: remember points before saving.
      final int pointsBefore =
          await _readUserPoints(
        currentUser.uid,
      );

      await batch.commit();

      // "Level up!" dialog (before closing the page).
      await _showLevelUpIfNeeded(
        pointsBefore: pointsBefore,
        pointsAdded: pointsResult.total,
      );

      // Recalculate statistics (runs in the background).
      refreshUserStats();

      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(
        SnackBar(
          content: Text(
            'Assignment saved! +${pointsResult.total} points earned 🎉',
          ),
        ),
      );

      Navigator.pop(
        context,
        true,
      );
    } on FirebaseException catch (e) {
      _showMessage(
        'Firebase error: ${e.message ?? e.code}',
      );
    } catch (e) {
      _showMessage(
        'Unable to save assignment.',
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving =
              false;

          _savingStatus =
              '';
        });
      }
    }
  }

  // =========================================================
  // BUILD
  // =========================================================

  @override
  Widget build(BuildContext context) {
    final String pageTitle =
        widget.isEditMode
            ? 'Update Assignment'
            : 'Add New Assignment';

    return Scaffold(
      backgroundColor:
          backgroundColor,

      body: Column(
        children: [
          // Shared top bar (lib/widgets/jimmy_top_bar.dart)
          // Back is blocked while saving.
          JimmyTopBar(
            backEnabled: !_isSaving,
          ),

          Expanded(
            child: Stack(
        children: [
          AbsorbPointer(
            absorbing:
                _isSaving,

            child:
                _buildFormContent(
                  pageTitle,
                ),
          ),

          if (_isSaving)
            Positioned.fill(
              child:
                  Container(
                color:
                    Colors.black
                        .withValues(
                  alpha:
                      0.18,
                ),

                child:
                    Center(
                  child:
                      Container(
                    width:
                        300,

                    padding:
                        const EdgeInsets.all(
                      28,
                    ),

                    decoration:
                        BoxDecoration(
                      color:
                          Colors.white,

                      borderRadius:
                          BorderRadius.circular(
                        20,
                      ),
                    ),

                    child:
                        Column(
                      mainAxisSize:
                          MainAxisSize.min,

                      children: [
                        const CircularProgressIndicator(
                          color:
                              yellowColor,
                        ),

                        const SizedBox(
                          height:
                              20,
                        ),

                        Text(
                          _savingStatus,

                          style:
                              const TextStyle(
                            fontWeight:
                                FontWeight.w700,

                            fontSize:
                                16,

                            color:
                                darkColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
            ),
          ),
        ],
      ),
    );
  }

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
            color: darkColor,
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
            color: greyText,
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
                softYellow,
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
    Color textColor = darkColor,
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
        color: cardColor,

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
                  color: softYellow,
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
                        color: greyText,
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
                        color: darkColor,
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
                        color: greyText,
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
          color: darkColor,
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
                color: greyText,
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
              greyText,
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
                yellowColor,

            width:
                2,
          ),
        ),
      ),
    );
  }

  // =========================================================
  // DATE SECTION
  // =========================================================

  /// "Today", "Tomorrow", "In 5 days", "2 days ago"
  String? _relativeDayText(
    DateTime? date,
  ) {
    if (date == null) {
      return null;
    }

    final DateTime now =
        DateTime.now();

    final int days =
        DateTime(
      date.year,
      date.month,
      date.day,
    )
            .difference(
              DateTime(
                now.year,
                now.month,
                now.day,
              ),
            )
            .inDays;

    if (days == 0) {
      return 'Today';
    }

    if (days == 1) {
      return 'Tomorrow';
    }

    if (days == -1) {
      return 'Yesterday';
    }

    if (days > 1) {
      return 'In $days days';
    }

    return '${days.abs()} days ago';
  }

  Widget _buildDateSection({
    required String title,
    required String helper,
    required DateTime? value,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    final String? relative =
        _relativeDayText(
      value,
    );

    final bool isPast =
        relative != null &&
            relative.endsWith('ago') ||
            relative == 'Yesterday';

    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,

      children: [
        _buildLabel(
          title,
          isRequired: true,
        ),

        const SizedBox(
          height: 8,
        ),

        Material(
          color:
              const Color(
            0xFFFFFCF0,
          ),

          borderRadius:
              BorderRadius.circular(
            14,
          ),

          child: InkWell(
            onTap:
                onTap,

            borderRadius:
                BorderRadius.circular(
              14,
            ),

            hoverColor:
                softYellow,

            child:
                Container(
              width:
                  double.infinity,

              padding:
                  const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 15,
              ),

              decoration:
                  BoxDecoration(
                borderRadius:
                    BorderRadius.circular(
                  14,
                ),
                border: Border.all(
                  color:
                      const Color(
                    0xFFEDE7D3,
                  ),
                ),
              ),

              child:
                  Row(
                children: [
                  Icon(
                    icon,
                    color: greyText,
                  ),

                  const SizedBox(
                    width: 12,
                  ),

                  Expanded(
                    child: Text(
                      _formatDate(
                        value,
                      ),
                      style: TextStyle(
                        fontWeight:
                            value == null
                                ? FontWeight
                                    .w400
                                : FontWeight
                                    .w700,
                        color: value == null
                            ? const Color(
                                0xFF98A2B3,
                              )
                            : darkColor,
                      ),
                    ),
                  ),

                  if (relative != null)
                    Container(
                      padding:
                          const EdgeInsets
                              .symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration:
                          BoxDecoration(
                        color: isPast
                            ? const Color(
                                0xFFFFE2E2,
                              )
                            : softYellow,
                        borderRadius:
                            BorderRadius
                                .circular(
                          20,
                        ),
                      ),
                      child: Text(
                        relative,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight:
                              FontWeight
                                  .w700,
                          color: isPast
                              ? const Color(
                                  0xFFB42318,
                                )
                              : darkColor,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),

        const SizedBox(
          height: 6,
        ),

        Text(
          helper,
          style:
              const TextStyle(
            fontSize: 12,
            color: greyText,
          ),
        ),
      ],
    );
  }

  // =========================================================
  // DEADLINE BONUS NOTE
  // =========================================================
  //
  // Shown only when the user moves the deadline LATER than
  // the original deadline (anti-cheat explanation).
  // =========================================================

  Widget _buildDeadlineBonusNote() {
    if (!widget.isEditMode ||
        _deadline == null ||
        _originalDeadline == null) {
      return const SizedBox.shrink();
    }

    final DateTime newDate =
        DateTime(
      _deadline!.year,
      _deadline!.month,
      _deadline!.day,
    );

    final DateTime originalDate =
        DateTime(
      _originalDeadline!.year,
      _originalDeadline!.month,
      _originalDeadline!.day,
    );

    if (!newDate.isAfter(
      originalDate,
    )) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding:
          const EdgeInsets.only(
        top: 12,
      ),
      child: Container(
        width:
            double.infinity,
        padding:
            const EdgeInsets.all(
          12,
        ),
        decoration:
            BoxDecoration(
          color:
              const Color(
            0xFFF8F6EE,
          ),
          borderRadius:
              BorderRadius.circular(
            12,
          ),
        ),
        child: Row(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.info_outline,
              size: 18,
              color: greyText,
            ),

            const SizedBox(
              width: 8,
            ),

            Expanded(
              child: Text(
                'Deadline extended. The finish-early bonus is still based on '
                'your original deadline (${_formatDate(_originalDeadline)}).',
                style:
                    const TextStyle(
                  fontSize: 12,
                  color: greyText,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================
  // PRIORITY
  // =========================================================

  static const Map<String, String> _priorityHints = {
    'Low':
        'Low: can wait, not many marks or plenty of time.',
    'Medium':
        'Medium: normal assignment, plan it into your week.',
    'High':
        'High: urgent or worth many marks. Do this first.',
  };

  Color _priorityColor(
    String value,
  ) {
    switch (value) {
      case 'High':
        return const Color(0xFFE5484D);
      case 'Low':
        return const Color(0xFF30A46C);
      default:
        return const Color(0xFFF5A524);
    }
  }

  Widget _buildPrioritySection() {
    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,

      children: [
        Row(
          children: [
            Expanded(
              child:
                  _priorityButton(
                'Low',
              ),
            ),

            const SizedBox(
              width: 10,
            ),

            Expanded(
              child:
                  _priorityButton(
                'Medium',
              ),
            ),

            const SizedBox(
              width: 10,
            ),

            Expanded(
              child:
                  _priorityButton(
                'High',
              ),
            ),
          ],
        ),

        const SizedBox(
          height: 10,
        ),

        Text(
          _priorityHints[_priority] ??
              '',
          style:
              const TextStyle(
            fontSize: 12,
            color: greyText,
          ),
        ),
      ],
    );
  }

  Widget _priorityButton(
    String value,
  ) {
    final bool selected =
        _priority ==
            value;

    final Color color =
        _priorityColor(
      value,
    );

    return Material(
      color: selected
          ? color.withValues(
              alpha: 0.12,
            )
          : Colors.white,

      borderRadius:
          BorderRadius.circular(
        14,
      ),

      child: InkWell(
        onTap: () {
          setState(() {
            _priority =
                value;
          });
        },

        borderRadius:
            BorderRadius.circular(
          14,
        ),

        child: AnimatedContainer(
          duration:
              const Duration(
            milliseconds: 160,
          ),

          padding:
              const EdgeInsets.symmetric(
            vertical: 14,
          ),

          decoration:
              BoxDecoration(
            borderRadius:
                BorderRadius.circular(
              14,
            ),
            border: Border.all(
              color: selected
                  ? color
                  : const Color(
                      0xFFEDE7D3,
                    ),
              width:
                  selected ? 2 : 1,
            ),
          ),

          child: Row(
            mainAxisAlignment:
                MainAxisAlignment.center,
            children: [
              Container(
                width: 10,
                height: 10,
                decoration:
                    BoxDecoration(
                  color: color,
                  shape:
                      BoxShape.circle,
                ),
              ),

              const SizedBox(
                width: 8,
              ),

              Text(
                value,
                style: TextStyle(
                  fontWeight: selected
                      ? FontWeight.w800
                      : FontWeight.w600,
                  color: darkColor,
                ),
              ),

              if (selected) ...[
                const SizedBox(
                  width: 6,
                ),

                Icon(
                  Icons.check_circle,
                  size: 16,
                  color: color,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // =========================================================
  // PROGRESS
  // =========================================================

  Widget _buildProgressSection() {
    return Container(
      padding:
          const EdgeInsets.all(
        22,
      ),

      decoration:
          BoxDecoration(
        color:
            const Color(
          0xFFFFFBEC,
        ),

        borderRadius:
            BorderRadius.circular(
          18,
        ),
      ),

      child:
          Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [
          Row(
            children: [
              const Text(
                'Current Progress',

                style:
                    TextStyle(
                  fontSize:
                      17,

                  fontWeight:
                      FontWeight.w700,
                ),
              ),

              const SizedBox(
                width: 4,
              ),

              // "How points work" button
              IconButton(
                tooltip:
                    'How points work',
                visualDensity:
                    VisualDensity.compact,
                onPressed: () {
                  showPointsInfoDialog(
                    context,
                  );
                },
                icon:
                    const Icon(
                  Icons.help_outline,
                  size: 20,
                  color:
                      greyText,
                ),
              ),

              const Spacer(),

              Text(
                '${_progress.round()}%',

                style:
                    const TextStyle(
                  fontSize:
                      17,

                  fontWeight:
                      FontWeight.w800,
                ),
              ),
            ],
          ),

          if (widget.isEditMode) ...[
            const SizedBox(
              height:
                  8,
            ),

            Text(
              'Previous progress: ${_originalProgress.round()}%',

              style:
                  const TextStyle(
                color:
                    greyText,

                fontSize:
                    13,
              ),
            ),
          ],

          Slider(
            value:
                _progress,

            min:
                0,

            max:
                100,

            divisions:
                20,

            activeColor:
                yellowColor,

            label:
                '${_progress.round()}%',

            onChanged:
                (
              value,
            ) {
              setState(() {
                _progress =
                    value;
              });
            },
          ),

          const SizedBox(
            height: 6,
          ),

          // Live points preview
          _buildPointsPreview(),
        ],
      ),
    );
  }

  // =========================================================
  // POINTS PREVIEW (under the slider)
  // =========================================================
  //
  // Tells the student, before saving:
  //   - how many points this save will give, or
  //   - why there are no new points, and
  //   - what the next reward is.
  // =========================================================

  Widget _buildPointsPreview() {
    final int progress =
        _progress.round();

    final PointsResult preview =
        _previewPoints();

    // Highest level the current progress is in.
    ProgressLevel? currentLevel;

    for (final ProgressLevel level
        in PointRules.levels) {
      if (progress >= level.threshold) {
        currentLevel = level;
      }
    }

    final ProgressLevel? nextLevel =
        nextLevelToEarn(
      progress: progress,
      rewardedLevels:
          preview.rewardedLevels,
    );

    String title;
    String? message;

    if (preview.hasRewards) {
      title =
          'Save now to earn +${preview.total} points';
    } else if (preview.completionRewarded &&
        progress >= 100) {
      title =
          'All points for this assignment are earned ✅';
    } else if (preview.completionRewarded) {
      title =
          'No new points for this update';

      message =
          'This assignment was already completed, so its points are already earned.';
    } else if (currentLevel != null) {
      title =
          'No new points for this update';

      message =
          'You already earned points for the ${currentLevel.name} level.';
    } else {
      title =
          'Move the slider to start earning points';
    }

    String? nextHint;

    if (nextLevel != null) {
      nextHint =
          'Next reward: reach ${nextLevel.threshold}% '
          '(${nextLevel.name}) for +${nextLevel.points} points';
    } else if (!preview.completionRewarded) {
      nextHint =
          'Next reward: complete it (100%) for '
          '+${PointRules.completeAssignment} points + time bonus';
    }

    return Container(
      width:
          double.infinity,

      padding:
          const EdgeInsets.all(
        14,
      ),

      decoration:
          BoxDecoration(
        color:
            Colors.white,

        borderRadius:
            BorderRadius.circular(
          14,
        ),

        border:
            Border.all(
          color:
              preview.hasRewards
                  ? yellowColor
                  : const Color(
                      0xFFEDE7D3,
                    ),
          width:
              preview.hasRewards
                  ? 1.5
                  : 1,
        ),
      ),

      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                preview.hasRewards
                    ? '🎯'
                    : '💡',
                style:
                    const TextStyle(
                  fontSize: 18,
                ),
              ),

              const SizedBox(
                width: 8,
              ),

              Expanded(
                child: Text(
                  title,
                  style:
                      const TextStyle(
                    fontWeight:
                        FontWeight.w700,
                    color:
                        darkColor,
                  ),
                ),
              ),
            ],
          ),

          if (message != null) ...[
            const SizedBox(
              height: 6,
            ),

            Text(
              message,
              style:
                  const TextStyle(
                fontSize: 12,
                color: greyText,
              ),
            ),
          ],

          if (preview.hasRewards) ...[
            const SizedBox(
              height: 10,
            ),

            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final PointReward reward
                    in preview.rewards)
                  Container(
                    padding:
                        const EdgeInsets
                            .symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration:
                        BoxDecoration(
                      color:
                          softYellow,
                      borderRadius:
                          BorderRadius
                              .circular(
                        20,
                      ),
                    ),
                    child: Text(
                      '${reward.emoji} ${reward.label}  +${reward.points}',
                      style:
                          const TextStyle(
                        fontSize: 12,
                        fontWeight:
                            FontWeight
                                .w600,
                        color:
                            darkColor,
                      ),
                    ),
                  ),
              ],
            ),
          ],

          if (preview.completedLate) ...[
            const SizedBox(
              height: 10,
            ),

            const Text(
              '🐢 Completed after the deadline: no time bonus, '
              'but you still get the completion points.',
              style:
                  TextStyle(
                fontSize: 12,
                color: greyText,
              ),
            ),
          ],

          if (nextHint != null) ...[
            const SizedBox(
              height: 10,
            ),

            Text(
              nextHint,
              style:
                  const TextStyle(
                fontSize: 12,
                color: greyText,
                fontWeight:
                    FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }

  // =========================================================
  // REFLECTION
  // =========================================================

  Widget _buildReflectionSection() {
    final bool isRequired =
        _progress >= 100;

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
                color: darkColor,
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
                    ? 'Required at 100%'
                    : 'Optional',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight:
                      FontWeight.w700,
                  color: isRequired
                      ? const Color(
                          0xFFB42318,
                        )
                      : greyText,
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
            color: greyText,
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
                    yellowColor,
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
                color: darkColor,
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
                  color: greyText,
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
            color: greyText,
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
                    color: greyText,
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
              color: greyText,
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
                    yellowColor,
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
          BoxDecoration(
        color: cardColor,
        borderRadius:
            BorderRadius.circular(
          22,
        ),
      ),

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
                  darkColor,
              side: const BorderSide(
                color:
                    Color(0xFFEDE7D3),
              ),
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
                  yellowColor,
              foregroundColor:
                  darkColor,
              elevation: 0,
              padding:
                  const EdgeInsets.symmetric(
                horizontal: 28,
                vertical: 17,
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
                    color: greyText,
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