import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../app/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../data/decks_providers.dart';
import '../domain/deck.dart';
import '../domain/deck_summary.dart';
import '../domain/deck_validator.dart';
import 'widgets/deck_card.dart';

/// Shared create/edit deck form screen.
///
/// When [deckId] is `null`, creates a new deck. When provided, loads the
/// existing deck and prepopulates all fields for editing.
class DeckFormScreen extends ConsumerStatefulWidget {
  const DeckFormScreen({super.key, this.deckId});

  final int? deckId;

  bool get isEditing => deckId != null;

  @override
  ConsumerState<DeckFormScreen> createState() => _DeckFormScreenState();
}

class _DeckFormScreenState extends ConsumerState<DeckFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();

  int _selectedColor = 0xFF17B8A6;
  Deck? _originalDeck;
  bool _initializedFromDb = false;
  bool _isLoadingDeck = false;
  bool _deckNotFound = false;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _nameController.addListener(_onPreviewChanged);
    _descriptionController.addListener(_onPreviewChanged);
    if (widget.isEditing) {
      _loadDeckForEditing(widget.deckId!);
    }
  }

  @override
  void dispose() {
    _nameController
      ..removeListener(_onPreviewChanged)
      ..dispose();
    _descriptionController
      ..removeListener(_onPreviewChanged)
      ..dispose();
    super.dispose();
  }

  void _onPreviewChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _loadDeckForEditing(int deckId) async {
    setState(() => _isLoadingDeck = true);
    try {
      final deck = await ref.read(deckRepositoryProvider).getDeckById(deckId);
      if (!mounted) return;
      if (deck == null) {
        setState(() {
          _deckNotFound = true;
          _isLoadingDeck = false;
        });
        return;
      }
      if (!_initializedFromDb) {
        _originalDeck = deck;
        _nameController.text = deck.name;
        _descriptionController.text = deck.description;
        _selectedColor = deck.color;
        _initializedFromDb = true;
      }
      setState(() => _isLoadingDeck = false);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _deckNotFound = true;
        _isLoadingDeck = false;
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
      final actions = ref.read(deckActionsProvider);
      if (widget.isEditing && _originalDeck != null) {
        final updated = await actions.updateDeck(
          _originalDeck!.copyWith(
            name: _nameController.text,
            description: _descriptionController.text,
            color: _selectedColor,
          ),
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(content: Text('Updated "${updated.name}".')),
          );
        context.pop(updated);
      } else {
        final created = await actions.createDeck(
          name: _nameController.text,
          description: _descriptionController.text,
          color: _selectedColor,
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(content: Text('Created "${created.name}".')),
          );
        context.pop(created);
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
                  : 'Could not create deck. Please try again.',
            ),
          ),
        );
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = FlashFlowTheme.of(context);

    if (_isLoadingDeck) {
      return Scaffold(
        appBar: AppBar(title: const Text('Edit Deck')),
        body: const Center(child: CircularProgressIndicator(strokeWidth: 2.5)),
      );
    }

    if (_deckNotFound) {
      return Scaffold(
        appBar: AppBar(title: const Text('Edit Deck')),
        body: EmptyStateView(
          icon: Icons.folder_off_outlined,
          title: 'Deck not found',
          message: 'This deck may have been deleted.',
          actionLabel: 'Back to My Decks',
          onAction: () => context.go(AppRoutes.decks),
        ),
      );
    }

    final normalizedName = DeckValidator.normalizeName(_nameController.text);
    final normalizedDesc = DeckValidator.normalizeDescription(
      _descriptionController.text,
    );
    final previewDeck = Deck(
      id: _originalDeck?.id ?? 0,
      name: normalizedName.isEmpty ? 'Your Deck Name' : normalizedName,
      description: normalizedDesc,
      color: _selectedColor,
      createdAt: _originalDeck?.createdAt ?? DateTime.now(),
      updatedAt: _originalDeck?.updatedAt ?? DateTime.now(),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEditing ? 'Edit Deck' : 'Create Deck'),
      ),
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
              const SectionHeader(title: 'Preview'),
              const SizedBox(height: AppSpacing.xs),
              DeckCard(
                summary: DeckSummary(deck: previewDeck),
                showMenu: false,
              ),
              const SizedBox(height: AppSpacing.lg),

              // Name field
              Text('Deck Name', style: theme.textTheme.titleSmall),
              const SizedBox(height: AppSpacing.xs),
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                maxLength: DeckValidator.maxNameLength,
                validator: DeckValidator.validateName,
                decoration: const InputDecoration(
                  hintText: 'e.g., Flutter Architecture',
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              // Description field
              Row(
                children: [
                  Text('Description', style: theme.textTheme.titleSmall),
                  const SizedBox(width: 6),
                  Text(
                    '(Optional)',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: brand.textMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              TextFormField(
                controller: _descriptionController,
                textCapitalization: TextCapitalization.sentences,
                maxLines: 3,
                minLines: 2,
                maxLength: DeckValidator.maxDescriptionLength,
                validator: DeckValidator.validateDescription,
                decoration: const InputDecoration(
                  hintText: 'What will you practice in this deck?',
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              // Color picker
              Text('Deck Color', style: theme.textTheme.titleSmall),
              const SizedBox(height: AppSpacing.xs + 2),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final color in AppColors.deckPalette)
                    _ColorSwatchTile(
                      color: color,
                      isSelected: _selectedColor == color.toARGB32(),
                      onTap: () {
                        setState(() => _selectedColor = color.toARGB32());
                      },
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),

              // Submit button
              FlashFlowPrimaryButton(
                label: widget.isEditing ? 'Save Changes' : 'Create Deck',
                icon: widget.isEditing
                    ? Icons.check_rounded
                    : Icons.add_rounded,
                isLoading: _isSubmitting,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ColorSwatchTile extends StatelessWidget {
  const _ColorSwatchTile({
    required this.color,
    required this.isSelected,
    required this.onTap,
  });

  final Color color;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final checkColor = color.computeLuminance() > 0.45
        ? AppColors.navy
        : Colors.white;

    return Semantics(
      button: true,
      selected: isSelected,
      label: 'Select deck color 0x${color.toARGB32().toRadixString(16)}',
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.pillBorder,
        child: AnimatedContainer(
          duration: AppDurations.fast,
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(
              color: isSelected
                  ? Theme.of(context).colorScheme.onSurface
                  : Colors.transparent,
              width: 2.5,
            ),
          ),
          child: isSelected
              ? Icon(Icons.check_rounded, color: checkColor, size: 22)
              : null,
        ),
      ),
    );
  }
}
