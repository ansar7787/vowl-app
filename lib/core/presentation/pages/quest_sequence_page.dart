import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/presentation/pages/quest_sequence_briefing_view.dart';
import 'package:vowl/core/presentation/pages/quest_sequence_controller.dart';
import 'package:vowl/core/presentation/pages/quest_sequence_header.dart';
import 'package:vowl/core/presentation/pages/quest_sequence_summary_view.dart';
import 'package:vowl/core/presentation/phases/phase_navigator.dart';
import 'package:vowl/core/presentation/widgets/game_dialog_helper.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_lifecycle_handler.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/toll_gate_helper.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';

/// Clean-Slate 2027 Swiss Bento sequence runner shell (`<= 270` lines).
class QuestSequencePage extends StatefulWidget {
  final String sequenceId;
  final List<GameQuest> quests;

  const QuestSequencePage({
    super.key,
    required this.sequenceId,
    required this.quests,
  });

  @override
  State<QuestSequencePage> createState() => _QuestSequencePageState();
}

class _QuestSequencePageState extends State<QuestSequencePage> {
  late final QuestSequenceController _controller;
  AppLifecycleListener? _lifecycleListener;
  Animation<double>? _secondaryAnimation;

  String get _activeUserId {
    try {
      final user = context.read<AuthBloc>().state.user;
      if (user != null && user.id.isNotEmpty) return user.id;
    } catch (_) {}
    try {
      final user = di.sl<AuthBloc>().state.user;
      if (user != null && user.id.isNotEmpty) return user.id;
    } catch (_) {}
    return 'guest';
  }

  @override
  void initState() {
    super.initState();
    _controller = QuestSequenceController(
      sequenceId: widget.sequenceId,
      initialQuests: widget.quests,
    );
    _lifecycleListener = AppLifecycleHandler.createListener(
      onResume: _syncFromLifecycle,
    );
    _restore();
  }

  Future<void> _restore() async {
    await _controller.restoreProgress(_activeUserId);
    if (mounted) await _syncWithUser(context.read<AuthBloc>().state.user);
  }

  void _syncFromLifecycle() {
    if (!mounted) return;
    _controller.isLaunching = false;
    _syncWithUser(context.read<AuthBloc>().state.user);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final modalRoute = ModalRoute.of(context);
    if (modalRoute != null &&
        modalRoute.secondaryAnimation != _secondaryAnimation) {
      _secondaryAnimation?.removeStatusListener(_onSecondaryStatus);
      _secondaryAnimation = modalRoute.secondaryAnimation;
      _secondaryAnimation?.addStatusListener(_onSecondaryStatus);
    }
  }

  void _onSecondaryStatus(AnimationStatus status) {
    if (status == AnimationStatus.dismissed && mounted) _syncFromLifecycle();
  }

  Future<void> _syncWithUser(UserEntity? user) async {
    await _controller.syncWithUser(user, _activeUserId);
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _secondaryAnimation?.removeStatusListener(_onSecondaryStatus);
    _lifecycleListener?.dispose();
    super.dispose();
  }

  Future<void> _startNextGame() async {
    if (_controller.isLaunching) return;
    if (_controller.isFinished) return _finishSequence();
    setState(() => _controller.isLaunching = true);

    final quest = _controller.quests[_controller.currentIndex];
    final currentUser = context.read<AuthBloc>().state.user;
    final target = _controller.resolveStepTarget(quest);

    if (TollGateHelper.handleTollGateIfNeeded(
      context: context,
      user: currentUser,
      gameType: target.gameType,
      level: target.level,
    )) {
      if (mounted) setState(() => _controller.isLaunching = false);
      return;
    }

    Object? result;
    try {
      result = await context.push(
        PhaseNavigator.resolveEntryRoute(
          user: currentUser,
          category: target.category,
          gameType: target.gameType,
          level: target.level,
        ),
      );
    } catch (_) {
    } finally {
      if (mounted) setState(() => _controller.isLaunching = false);
    }
    if (!mounted) return;

    final user = context.read<AuthBloc>().state.user;
    final clearedNatively =
        user?.completedLevels[target.gameType]?.contains(target.level) ?? false;
    if (result == true || clearedNatively) {
      final prev = _controller.currentIndex;
      await _syncWithUser(user);
      if (_controller.currentIndex == prev && !_controller.isFinished) {
        _controller.currentIndex++;
        await _controller.saveStepProgress(_activeUserId);
      }
      if (!mounted) return;
      if (di.sl.isRegistered<HapticService>()) di.sl<HapticService>().selection();
      context.read<AuthBloc>().add(const AuthRefreshUser());
      if (_controller.isFinished) {
        _finishSequence();
      } else {
        setState(() {});
      }
    } else {
      setState(() {});
      GameDialogHelper.showPremiumSnackBar(
        context,
        context.tr(
          'quest_sequence.part_cancelled',
          fallback: 'Quest part cancelled. You can try again or exit.',
        ),
        icon: Icons.info_outline_rounded,
        color: Colors.orange,
      );
    }
  }

  Future<void> _replayQuest(GameQuest quest) async {
    if (_controller.isLaunching) return;
    setState(() => _controller.isLaunching = true);
    try {
      await context.push(_controller.resolveReplayRoute(quest));
    } catch (_) {
    } finally {
      if (mounted) setState(() => _controller.isLaunching = false);
    }
  }

  Future<void> _finishSequence() async {
    if (_controller.hasFinishedSequence) {
      final router = GoRouter.maybeOf(context);
      (router != null && router.canPop()) ? router.pop(true) : Navigator.of(context).maybePop(true);
      return;
    }
    _controller.hasFinishedSequence = true;
    try { context.read<AuthBloc>().add(const AuthRefreshUser()); } catch (_) {}
    await _controller.recordCompletionLocally(_activeUserId);
    if (!mounted) return;
    final title = _controller.resolveTitle(context);
    GameDialogHelper.showCompletion(
      context,
      xp: 0,
      coins: 0,
      title: context.tr('quest_sequence.completed_title', fallback: 'QUEST COMPLETED!'),
      description: context.tr('quest_sequence.completed_description', fallback: 'You finished {}! Great work on your training.', args: [title]),
      buttonText: context.tr('quest_sequence.finish_button', fallback: 'FINISH'),
      popResult: true,
      isSequenceCompletion: true,
    );
  }

  void _popRoute() {
    final router = GoRouter.maybeOf(context);
    (router != null && router.canPop()) ? router.pop() : Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final accent = _controller.resolveAccentColor(isDark: context.isDark);
    final title = _controller.resolveTitle(context);

    return BlocListener<AuthBloc, AuthState>(
      listenWhen: (prev, curr) => prev.user != curr.user,
      listener: (_, state) => _syncWithUser(state.user),
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              QuestSequenceHeader(
                badge: _controller.resolveBadge(),
                title: title,
                currentIndex: _controller.currentIndex,
                totalQuests: _controller.quests.length,
                accent: accent,
                onClose: _popRoute,
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(16, 12, 16, MediaQuery.paddingOf(context).bottom + 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      VowlProgressBar(progress: _controller.progress, height: 5, activeColor: accent, trackColor: tokens.divider),
                      const SizedBox(height: 14),
                      if (_controller.quests.isEmpty)
                        QuestSequenceEmptyView(accent: accent, onBack: _popRoute)
                      else if (_controller.isFinished)
                        QuestSequenceSummaryView(sequenceTitle: title, roundsCount: _controller.quests.length, onFinish: _finishSequence)
                      else ...[
                        QuestSequenceBriefingView(
                          quests: _controller.quests,
                          currentIndex: _controller.currentIndex,
                          accentColor: accent,
                          isLaunching: _controller.isLaunching,
                          onStartNext: _startNextGame,
                          onReplayStep: _replayQuest,
                        ),
                        const SizedBox(height: 16),
                        VowlBentoButton(
                          label: _controller.isLaunching
                              ? '...'
                              : context.tr('quest_sequence.continue_button', args: ['${_controller.currentIndex + 1}'], fallback: 'Start Round ${_controller.currentIndex + 1}'),
                          backgroundColor: accent,
                          trailingIcon: Icons.play_arrow_rounded,
                          onTap: _controller.isLaunching ? null : _startNextGame,
                        ),
                      ],
                    ],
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
