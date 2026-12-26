import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../app/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../decks/data/decks_providers.dart';
import '../../decks/domain/deck.dart';
import '../data/cards_providers.dart';
import '../domain/card_validator.dart';
import '../domain/study_card.dart';

/// Shared create/edit flashcard form screen.
///
/// When [cardId] is `null`, creates a new flashcard in [deckId] using existing
/// FSRS/database defaults. When provided, loads the existing card and updates
/// only its front/back content so scheduling progress is strictly preserved.
class CardFormScreen extends ConsumerStatefulWidget {
  const CardFormScreen({
    super.key,
    required this.deckId,
    this.cardId,
  });

  final int deckId;
  final int? cardId;

  bool get isEditing => cardId != null;

  @override
  ConsumerState<CardFormScreen> createState() => _CardFormScreenState();
}

class _CardFormScreenState extends ConsumerState<CardFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _frontController = TextEditingController();
  final _backController = TextEditingController();

  Deck? _deck;
  StudyCard? _originalCard;
  bool _initializedFromDb = false;
  bool _isLoading = true;
  bool _notFound = false;
  bool _loadFailed = false;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  @override
  void dispose() {
    _frontController.dispose();
    _backController.dispose();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    setState(() {
      _isLoading = true;
      _notFound = false;
      _loadFailed = false;
    });

    try {
      final deck = await ref
          .read(deckRepositoryProvider)
          .getDeckById(widget.deckId);
      if (!mounted) return;
      if (deck == null) {
        setState(() {
          _notFound = true;
          _isLoading = false;
        });
        return;
      }

      if (widget.isEditing) {
        final card = await ref
            .read(cardRepositoryProvider)
            .getCardById(widget.cardId!);
        if (!mounted) return;
        if (card == null || card.deckId != widget.deckId) {
          setState(() {
            _deck = deck;
            _notFound = true;
            _isLoading = false;
          });
          return;
        }
        if (!_initializedFromDb) {
          _originalCard = card;
          _frontController.text = card.question;
          _backController.text = card.answer;
          _initializedFromDb = true;
        }
      }

      setState(() {
        _deck = deck;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadFailed = true;
        _isLoading = false;
      });
    }
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    final form = _formKey.currentState;
    if (form == null || !form.validate()) return;

    FocusScope.of(context).unfocus();
    setState(() => _isSubmitting = true);

    try {
      final actions = ref.read(cardActionsProvider);
      if (widget.isEditing && _originalCard != null) {
        final updated = await actions.updateCardContent(
          id: _originalCard!.id,
          front: _frontController.text,
          back: _backController.text,
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(content: Text('Flashcard updated.')),
          );
        if (context.canPop()) {
          context.pop(updated);
        } else {
          context.go(AppRoutes.cardDetailsPath(widget.deckId, updated.id));
        }
      } else {
        final created = await actions.createCard(
          deckId: widget.deckId,
          front: _frontController.text,
          back: _backController.text,
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(content: Text('Flashcard created.')),
          );
        if (context.canPop()) {
          context.pop(created);
        } else {
          context.go(AppRoutes.deckCardsPath(widget.deckId));
        }
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              widget.isEditing
                  ? 'Could not save changes. Please try again.'
                  : 'Could not create flashcard. Please try again.',
            ),
          ),
        );
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  void _cancel() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.deckCardsPath(widget.deckId));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = FlashFlowTheme.of(context);
    final title = widget.isEditing ? 'Edit Flashcard' : 'Create Flashcard';

    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: Text(title)),
        body: const Center(child: CircularProgressIndicator(strokeWidth: 2.5)),
      );
    }

    if (_loadFailed) {
      return Scaffold(
        appBar: AppBar(title: Text(title)),
        body: EmptyStateView(
          icon: Icons.error_outline_rounded,
          title: 'Unable to load form',
          message: 'Please try again in a moment.',
          actionLabel: 'Retry',
          accentColor: theme.colorScheme.error,
          onAction: _loadInitialData,
        ),
      );
    }

    if (_notFound || _deck == null) {
      return Scaffold(
        appBar: AppBar(title: Text(title)),
        body: EmptyStateView(
          icon: Icons.note_outlined,
          title: widget.isEditing ? 'Flashcard not found' : 'Deck not found',
          message: widget.isEditing
              ? 'This flashcard may have been deleted.'
              : 'The selected deck could not be found.',
          actionLabel: widget.isEditing
              ? 'Back to Cards'
              : 'Back to My Decks',
          onAction: () => context.go(
            widget.isEditing
                ? AppRoutes.deckCardsPath(widget.deckId)
                : AppRoutes.decks,
          ),
        ),
      );
    }

    final deckAccent = Color(_deck!.color);

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        top: false,
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.xs,
              AppSpacing.md,
              AppSpacing.xxl,
            ),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            children: [
              // Deck association pill
              Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xs - 2,
                  ),
                  decoration: BoxDecoration(
                    color: deckAccent.withValues(alpha: 0.14),
                    borderRadius: AppRadii.pillBorder,
                    border: Border.all(
                      color: deckAccent.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.style_rounded, size: 15, color: deckAccent),
                      const SizedBox(width: 6),
                      Text(
                        _deck!.name,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: deckAccent,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              // Front content field
              Text('Front Content', style: theme.textTheme.titleSmall),
              const SizedBox(height: 4),
              Text(
                'The prompt or question you will recall.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: brand.textMuted,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              TextFormField(
                controller: _frontController,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.next,
                minLines: 3,
                maxLines: 6,
                validator: CardValidator.validateFront,
                decoration: const InputDecoration(
                  hintText: 'e.g., What is spaced repetition?',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              // Back content field
              Text('Back Content', style: theme.textTheme.titleSmall),
              const SizedBox(height: 4),
              Text(
                'The answer or explanation revealed after recalling.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: brand.textMuted,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              TextFormField(
                controller: _backController,
                textCapitalization: TextCapitalization.sentences,
                minLines: 4,
                maxLines: 8,
                validator: CardValidator.validateBack,
                decoration: const InputDecoration(
                  hintText:
                      'e.g., Reviewing information at increasing intervals to '
                      'strengthen long-term memory.',
                  alignLabelWithHint: true,
                ),
              ),

              if (widget.isEditing) ...[
                const SizedBox(height: AppSpacing.md),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      size: 16,
                      color: brand.textMuted,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Editing content preserves your learning progress, '
                        'review history, and upcoming due date.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: brand.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              ],

              const SizedBox(height: AppSpacing.xl),

              // Save & Cancel actions
              Row(
                children: [
                  Expanded(
                    child: FlashFlowSecondaryButton(
                      label: 'Cancel',
                      onPressed: _isSubmitting ? null : _cancel,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: FlashFlowPrimaryButton(
                      label: widget.isEditing ? 'Save Changes' : 'Save Card',
                      icon: widget.isEditing
                          ? Icons.check_rounded
                          : Icons.add_rounded,
                      isLoading: _isSubmitting,
                      onPressed: _submit,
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
