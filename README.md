# FlashFlow — Your Personal Learning & Memory Companion

**Remember More. Forget Less.**

FlashFlow is an offline-first spaced repetition learning companion built with Flutter to help students, professionals, and lifelong learners organize knowledge and retain information effectively.

## Technology Stack

- **Flutter** & **Dart**
- **Riverpod 3** — Reactive state management and dependency injection
- **GoRouter** — Declarative navigation with persistent shell routing
- **Drift SQLite** — Offline-first local relational database with foreign-key cascades
- **FSRS** — Free Spaced Repetition Scheduler (`fsrs`)
- **Material 3** — Adaptive light and dark theme design system
- **flutter_tts** & **speech_to_text** — Optional hands-free voice study support (English & Tamil)
- **flutter_local_notifications** — Offline Focus Mode reminders

## Completed Modules

1. **Foundation & Design System** — Navy (`#101827`), Teal (`#17B8A6`), and Amber (`#F4B860`) design tokens, light/dark themes, reusable UI widgets, and bottom-navigation shell.
2. **Database Architecture** — Drift SQLite schema (`decks`, `cards`, `review_logs`, `app_settings`) with DAOs, repositories, foreign-key enforcement, and cascade deletes.
3. **FSRS Scheduling Engine** — Stateless `FsrsEngine`, `FsrsCardConverter`, and transactional `DriftStudyReviewService` for atomic review updates and interval previews.
4. **Onboarding & First-Launch Experience** — Multi-page onboarding flow with versioned completion persistence and launch loading gate.
5. **Deck Management** — Create, edit, delete (with confirmation), search, and view live card/due statistics for decks.
6. **Flashcard Management** — Deck card listing, create/edit/delete flashcards, content validation, FSRS-preserving edits, case-insensitive search, state filters (`New`, `Learning`, `Review`), and card details view.
7. **Study Sessions, Voice Assistant & Focus Mode** — Distraction-free due/all study sessions, animated answer reveal, four FSRS ratings, completion summary, optional TTS/STT voice controls, daily Focus Mode timer & scheduling, 10-minute local reminders, and permission-gated Android Do Not Disturb integration.
8. **Dashboard** — Live **Today** home screen with time-based greeting, daily review goal progress, overview metrics, quick actions, due/overdue breakdown, study streaks, 7-day weekly activity chart, deck showcase, and recent activity feed.

## Getting Started

```bash
flutter pub get
dart run build_runner build
flutter analyze
flutter test --reporter expanded
```

### Helpful Flutter Resources

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)
- [Flutter online documentation](https://docs.flutter.dev/)
