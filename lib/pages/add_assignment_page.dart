import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../data/ai_helper.dart';
import '../data/level_rules.dart';
import '../data/points_rules.dart';
import '../data/user_stats.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/jimmy_card.dart';
import '../widgets/jimmy_top_bar.dart';
import '../widgets/level_widgets.dart';
import '../widgets/points_info_dialog.dart';
import '../widgets/points_reward_dialog.dart';
import '../widgets/hex_widgets.dart';

part 'add_assignment/points_helpers.dart';
part 'add_assignment/form_layout.dart';
part 'add_assignment/date_priority.dart';
part 'add_assignment/progress_points.dart';
part 'add_assignment/reflection_evidence.dart';
part 'add_assignment/ai_helper_card.dart';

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

  final TextEditingController _requirementController =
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

  // When the assignment was created (edit mode). Used for
  // the "no time bonus on the same day" rule.
  DateTime? _createdAt;

  // New assignments only: false when today's create rewards
  // (PointRules.maxCreateRewardsPerDay) are used up.
  bool _createRewardAllowed = true;

  // =========================================================
  // JIMMY AI (lib/data/ai_helper.dart)
  // =========================================================

  /// Saved progress when Jimmy AI was last used (null = never).
  int? _aiUsedAtProgress;

  /// Last answer from Jimmy AI (kept on the assignment).
  String _aiText = '';

  bool _aiLoading = false;

  String? _aiError;

  /// Changes on every request and on Cancel, so a cancelled
  /// request is ignored when its answer arrives.
  int _aiRequestId = 0;

  /// Answer shown before the current request (restored on Cancel).
  String _aiPreviousText = '';

  // =========================================================
  // COLORS
  // =========================================================

  static const Color backgroundColor =
      Color(0xFFFFF9EC);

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

      _requirementController.text =
          (data['requirement'] ?? '').toString();

      final dynamic aiHelp =
          data['aiHelp'];

      if (aiHelp is Map) {
        _aiText =
            (aiHelp['text'] ?? '').toString();

        final dynamic usedAt =
            aiHelp['progress'];

        if (usedAt is num) {
          _aiUsedAtProgress =
              usedAt.round();
        }
      }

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

      final dynamic createdAt =
          data['createdAt'];

      if (createdAt is Timestamp) {
        _createdAt =
            createdAt.toDate();
      }

      // =====================================================
      // NEW UPDATE MUST START EMPTY
      // =====================================================

      _reflectionController.clear();
      _evidenceLinkController.clear();
    }

    if (!widget.isEditMode) {
      _loadCreateRewardAllowed();
    } else if (_aiAvailable) {
      // Get ready for Jimmy AI so the first answer starts sooner.
      AiHelper.warmUp();
    }
  }

  /// Reflection is required only when the progress changes
  /// (new assignments start from 0%). Editing only the name,
  /// deadline or other details does not need a reflection.
  bool get _reflectionRequired =>
      _progress.round() !=
      _originalProgress.round();

  /// Checks today's create rewards, so the live preview
  /// shows the right points for a new assignment.
  Future<void> _loadCreateRewardAllowed() async {
    final bool allowed =
        await _isCreateRewardAllowedToday();

    if (!mounted) return;

    setState(() {
      _createRewardAllowed =
          allowed;
    });
  }

  /// True when Jimmy AI can be used now (edit mode only,
  /// once per saved progress level).
  bool get _aiAvailable =>
      widget.isEditMode &&
      AiHelper.canUse(
        usedAtProgress: _aiUsedAtProgress,
        savedProgress: _originalProgress.round(),
      );

  /// Asks Jimmy AI to explain the requirement, then records
  /// the use on the assignment so it works once per progress.
  Future<void> _askJimmyAi() async {
    final String requirement =
        _requirementController.text.trim();

    if (!_aiAvailable || _aiLoading) return;

    if (requirement.length <
        AiHelper.minRequirementLength) {
      setState(() {
        _aiError =
            'Paste the assignment requirement in Step 1 first '
            '(at least ${AiHelper.minRequirementLength} characters).';
      });
      return;
    }

    final String previousText = _aiText;
    final int requestId = ++_aiRequestId;
    _aiPreviousText = previousText;

    setState(() {
      _aiLoading = true;
      _aiError = null;
      _aiText = '';
    });

    final int savedProgress =
        _originalProgress.round();

    try {
      String text = '';

      await for (final String soFar
          in AiHelper.explainStream(
        title: _assignmentNameController.text,
        courseCode: _courseCodeController.text,
        requirement: requirement,
        progress: savedProgress,
        deadline: _deadline,
      )) {
        text = soFar;

        // Cancelled: leaving the loop also stops the request.
        if (!mounted || requestId != _aiRequestId) return;

        // Show the answer while Jimmy is still writing.
        setState(() {
          _aiText = text;
        });
      }

      if (requestId != _aiRequestId) return;

      await FirebaseFirestore.instance
          .collection('assignments')
          .doc(widget.assignmentId)
          .update({
        'requirement': requirement.length >
                AiHelper.maxRequirementLength
            ? requirement.substring(
                0,
                AiHelper.maxRequirementLength,
              )
            : requirement,
        'aiHelp': {
          'text': text,
          'progress': savedProgress,
          'createdAt':
              FieldValue.serverTimestamp(),
        },
      });

      if (!mounted) return;

      setState(() {
        _aiText = text;
        _aiUsedAtProgress = savedProgress;
      });
    } on AiHelperException catch (e) {
      if (!mounted || requestId != _aiRequestId) return;
      setState(() {
        // Failed: keep the old answer and do not use up the turn.
        _aiText = previousText;
        _aiError = e.message;
      });
    } catch (_) {
      if (!mounted || requestId != _aiRequestId) return;
      setState(() {
        _aiError =
            'Could not save Jimmy AI\'s answer. Please try again.';
      });
    } finally {
      if (mounted && requestId == _aiRequestId) {
        setState(() {
          _aiLoading = false;
        });
      }
    }
  }

  /// Stops the current Jimmy AI request. Nothing is saved and the
  /// student keeps their one use for this progress.
  void _cancelJimmyAi() {
    if (!_aiLoading) return;

    setState(() {
      _aiRequestId++;
      _aiLoading = false;
      _aiText = _aiPreviousText;
      _aiError = null;
    });
  }

  @override
  void dispose() {
    _assignmentNameController.dispose();
    _courseCodeController.dispose();
    _infoController.dispose();
    _requirementController.dispose();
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

    String requirement =
        _requirementController
            .text
            .trim();

    if (requirement.length >
        AiHelper.maxRequirementLength) {
      requirement = requirement.substring(
        0,
        AiHelper.maxRequirementLength,
      );
    }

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

    if (_reflectionRequired &&
        reflection.isEmpty) {
      _showMessage(
        'You changed the progress. Please write a reflection about what you did.',
      );
      return;
    }

    if (_reflectionRequired &&
        reflection.length <
            PointRules.minReflectionLength) {
      _showMessage(
        'Your reflection is too short. Please write at least '
        '${PointRules.minReflectionLength} characters about what you did.',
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
          createdAt:
              latestData['createdAt']
                      is Timestamp
                  ? (latestData['createdAt']
                          as Timestamp)
                      .toDate()
                  : null,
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

          'requirement':
              requirement,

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

        // Count progress updates (Moving Forward /
        // Progress Tracker badges).
        if (_progress.round() !=
            _originalProgress.round()) {
          batch.set(
            FirebaseFirestore.instance
                .collection('users')
                .doc(currentUser.uid),
            {
              'progressUpdates':
                  FieldValue.increment(1),
            },
            SetOptions(
              merge: true,
            ),
          );
        }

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

        // Points pop-up + "Level up!" (before closing the
        // page).
        await _showRewardsAndLevelUp(
          pointsBefore: pointsBefore,
          result: pointsResult,
        );

        // Recalculate statistics, weekly goal and streak
        // (runs in the background).
        refreshUserStats();

        _setSavingStatus(
          'Update saved!',
        );

        if (!mounted) return;

        // The points pop-up already celebrated the reward.
        if (!pointsResult.hasRewards) {
          ScaffoldMessenger.of(context)
              .showSnackBar(
            const SnackBar(
              content: Text(
                'Progress updated successfully!',
              ),
            ),
          );
        }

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
      // The daily create limit is checked again here, so it
      // is always up to date when saving.
      final bool createRewardAllowed =
          await _isCreateRewardAllowedToday();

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
        createRewardAllowed:
            createRewardAllowed,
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

        'requirement':
            requirement,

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

      // Points pop-up + "Level up!" (before closing the
      // page).
      await _showRewardsAndLevelUp(
        pointsBefore: pointsBefore,
        result: pointsResult,
      );

      // Recalculate statistics (runs in the background).
      refreshUserStats();

      if (!mounted) return;

      // The points pop-up already celebrated the reward.
      if (!pointsResult.hasRewards) {
        ScaffoldMessenger.of(context)
            .showSnackBar(
          const SnackBar(
            content: Text(
              'Assignment saved!',
            ),
          ),
        );
      }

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

      body: Stack(
        fit: StackFit.expand,
        children: [
          const Positioned.fill(
            child: CustomPaint(
              painter: AuthDotsPainter(),
            ),
          ),

          Column(
        children: [
          // Shared top bar (lib/widgets/jimmy_top_bar.dart)
          // Back is blocked while saving.
          JimmyTopBar(
            current: JimmyNavPage.assignments,
            onSubPage: true,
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
        ],
      ),
    );
  }


  void _setPriority(
    String value,
  ) {
    setState(() {
      _priority =
          value;
    });
  }

  void _setProgress(
    double value,
  ) {
    setState(() {
      _progress =
          value;
    });
  }
}
