# Vocabulary Data Fetching Architecture

This document explains the current vocabulary data flow after the local-first
refactor. The goal is to keep screens fast and predictable by using Hive as the
main display source, while the server is used only for controlled sync and
fallback behavior.

## Goals

- Reduce repeated Supabase/API requests from individual screens.
- Show vocabulary quickly from local Hive storage.
- Keep vocabulary fresh when the server says an update is available.
- Avoid loading the full vocabulary list into memory when a page only needs a
  count, range, or quiz sample.
- Centralize server/cache decisions in the repository layer.
- Safely use cached data when the update check or server request fails.

## High-Level Architecture

```mermaid
flowchart LR
    UI["Screens / Pages"] --> Providers["Riverpod Providers"]
    Providers --> Repository["VocabularyRepository"]
    Repository --> Hive["Hive Local Storage"]
    Repository --> Supabase["Supabase API"]

    Hive --> Display["Vocabulary Display Data"]
    Supabase --> Sync["Fresh Data Sync"]
    Sync --> Hive
```

### Responsibility Split

| Layer | Responsibility |
| --- | --- |
| Screens | Render UI and request data from providers. Screens should not decide whether data comes from server or Hive. |
| Riverpod Providers | Expose app state and call repository methods. Providers coordinate UI-facing loading/success/error states. |
| Repository | Main data policy layer. Decides when to read Hive, when to sync, and when to fallback to server. |
| Local Data Source | Reads/writes Hive boxes, indexes vocabulary by JLPT level, supports range reads and bounded quiz sampling. |
| Remote Data Source | Talks to Supabase vocabulary tables. Used for sync and fallback only. |
| System Update Data Source | Reads server update metadata and stores local update timestamps. |

## Important Files

| File | Purpose |
| --- | --- |
| `lib/features/vocabulary/data/repositories/vocabulary_repository.dart` | Repository contract, including sync and quiz-specific local-first methods. |
| `lib/features/vocabulary/data/repositories/impl/vocabulary_repository_impl.dart` | Main local-first data policy and sync implementation. |
| `lib/features/vocabulary/data/providers/vocabulary_provider.dart` | Riverpod providers, including vocabulary sync controller. |
| `lib/features/vocabulary/data/datasources/vocabulary_local_datasource.dart` | Hive reads/writes, level index, range reads, quiz count/sample helpers. |
| `lib/features/vocabulary/data/datasources/vocabulary_remote_datasource.dart` | Supabase vocabulary fetch/count/range API calls. |
| `lib/features/vocabulary/data/datasources/system_update_datasource.dart` | Server/local update timestamp checks. |
| `lib/features/vocabulary/presentation/pages/home_page.dart` | Starts background vocabulary sync when Home opens. |
| `lib/features/quiz/data/providers/quiz_setup_provider.dart` | Reads quiz counts through repository, not by loading full vocabulary. |
| `lib/features/quiz/data/providers/quiz_providers.dart` | Reads bounded quiz vocabulary samples through repository. |

## Current Flow

Home triggers sync once through a centralized controller. Other pages read from
Hive-first providers and repository methods.

```mermaid
flowchart TD
    Home["Home Page Opens"] --> SyncController["VocabularySyncController"]
    SyncController --> SyncRepo["syncVocabularyIfNeeded"]

    SyncRepo --> CacheCount["Check Hive cache count per JLPT level"]
    CacheCount --> HasCache{"Hive has level data?"}

    HasCache -- No --> FetchLevel["Fetch full level from Supabase"]
    HasCache -- Yes --> UpdateMeta["Check system_update metadata"]

    UpdateMeta --> NeedsUpdate{"Server data newer?"}
    NeedsUpdate -- Yes --> FetchLevel
    NeedsUpdate -- No --> KeepCache["Keep existing Hive data"]

    FetchLevel --> SaveHive["Replace level data in Hive"]
    SaveHive --> SaveMeta["Save local update timestamp"]

    UpdateMeta -- Check fails --> CacheFallback["Use cached Hive data"]

    VocabCard["Vocabulary Card Page"] --> RangeRead["Read vocabulary range from Hive"]
    QuizSetup["Quiz Setup Page"] --> CountRead["Read quiz counts from Hive"]
    QuizPage["Quiz Page"] --> SampleRead["Read bounded quiz sample from Hive"]

    RangeRead --> Render["Render UI"]
    CountRead --> Render
    SampleRead --> Render
```

## Sync Flow

The sync flow is started by Home:

```dart
ref.read(vocabularySyncControllerProvider.notifier).syncIfNeeded();
```

The sync controller calls:

```dart
repository.syncVocabularyIfNeeded(force: false);
```

For each JLPT level (`N5`, `N4`, `N3`, `N2`, `N1`), the repository:

1. Checks the local Hive count for that level.
2. If Hive is empty, fetches the level from Supabase and saves it.
3. If Hive has data, checks `system_update` metadata.
4. If the server timestamp is newer, fetches and replaces that level in Hive.
5. If the server timestamp is not newer, keeps the local cache.
6. If the update check fails but Hive has data, continues using Hive.
7. If both Hive and server fail, reports a blocking failure for that level.

```mermaid
flowchart TD
    Start["syncVocabularyIfNeeded"] --> LevelLoop["For each JLPT level"]
    LevelLoop --> LocalCount["Read local Hive count"]
    LocalCount --> Empty{"Local count is 0?"}

    Empty -- Yes --> Fetch["Fetch level from server"]
    Empty -- No --> CheckUpdate["Check system_update"]

    CheckUpdate --> Newer{"Server timestamp newer?"}
    Newer -- Yes --> Fetch
    Newer -- No --> Skip["Skip fetch"]

    CheckUpdate -- Error and cache exists --> Cached["Use cached data"]
    CheckUpdate -- Error and no cache --> Fetch

    Fetch --> Success{"Fetch succeeds?"}
    Success -- Yes --> Save["Save vocabulary and update metadata"]
    Success -- No and cache exists --> Cached
    Success -- No and no cache --> Failed["Mark level failed"]
```

## Read Flow For Vocabulary Cards

Vocabulary learning now asks for a level range through:

```dart
vocabularyRangeProvider((level: level, offset: offset, limit: limit))
```

The repository reads a range from Hive first:

```mermaid
flowchart TD
    Page["Vocabulary Learning Page"] --> Provider["vocabularyRangeProvider"]
    Provider --> Repo["getVocabularyByLevelWithRange"]
    Repo --> HiveRange["Hive range read using level index"]
    HiveRange --> Complete{"Range complete?"}

    Complete -- Yes --> ReturnCache["Return cached range"]
    Complete -- No --> ServerFallback["Fetch missing range from server"]
    ServerFallback --> SaveRange["Merge range into Hive"]
    SaveRange --> ReturnFresh["Return fetched range"]
    ServerFallback -- Fails --> ReturnPartial["Return cached partial/empty list"]
```

Important note: cached range reads no longer start a hidden background server
refresh. Server fallback happens only when the requested cache range is missing
or incomplete.

## Read Flow For Quiz Setup

Quiz setup needs counts, not full vocabulary objects.

Current flow:

```mermaid
flowchart TD
    QuizSetup["Quiz Setup Page"] --> CountsProvider["quizCountsProvider"]
    CountsProvider --> Repo["getQuizVocabularyCountByLevel"]
    Repo --> Hive["Hive local quiz count"]
    Hive --> UI["Show max available questions"]
```

This avoids the previous behavior of loading each level's full vocabulary list
only to calculate quiz counts.

## Read Flow For Quiz Questions

Quiz questions need a bounded sample, not the full vocabulary list.

Current flow:

```mermaid
flowchart TD
    QuizPage["Vocabulary Quiz Page"] --> Controller["VocabularyQuizController"]
    Controller --> Provider["quizVocabularyProvider"]
    Provider --> Repo["getQuizVocabularyByLevel"]
    Repo --> HiveSample["Hive bounded reservoir sample"]
    HiveSample --> BuildQuestions["Build quiz questions"]
    BuildQuestions --> RenderQuiz["Render quiz"]
```

The local datasource uses reservoir sampling, so memory stays bounded by the
requested quiz sample limit.

## Failure Behavior

```mermaid
flowchart TD
    NeedData["Need vocabulary data"] --> TryHive["Try Hive first"]
    TryHive --> HasData{"Hive has usable data?"}

    HasData -- Yes --> ShowCache["Show cached data"]
    HasData -- No --> TryServer["Try server fallback"]

    TryServer --> ServerOk{"Server succeeds?"}
    ServerOk -- Yes --> SaveAndShow["Save to Hive and show"]
    ServerOk -- No --> EmptyOrError["Show empty/error state"]

    SyncCheck["Home update check"] --> CheckOk{"Update check succeeds?"}
    CheckOk -- Yes --> NormalSync["Fetch only if update needed"]
    CheckOk -- No --> KeepCache["Keep existing Hive cache"]
```

## Current Benefits

- Pages load faster because Hive is the primary display source.
- API calls are centralized in the repository/sync flow.
- Quiz setup avoids full-list loading.
- Quiz generation uses bounded local sampling.
- Cached data remains usable during network/server failures.
- The data flow is easier to reason about:
  - Home starts sync.
  - Repository decides cache/server behavior.
  - Screens display provider state.

## Suggestions / Next Improvements

### 1. Add Home Sync Status UI

The sync controller already exposes phases:

- `idle`
- `syncing`
- `success`
- `cacheFallback`
- `error`

Home could show a small, non-blocking status:

- "Checking vocabulary updates..."
- "Vocabulary is up to date"
- "Vocabulary updated"
- "Offline vocabulary shown"

### 2. Add Manual Refresh

A future settings/debug action can call:

```dart
ref.read(vocabularySyncControllerProvider.notifier).syncIfNeeded(force: true);
```

This gives users or testers a way to force-refresh vocabulary data.

### 3. Add Sync Tests

Recommended tests:

- cache exists and server says no update: no full fetch happens.
- cache exists and server says update needed: fetch and replace level.
- update check fails and cache exists: cached fallback is reported.
- cache empty and server fails: blocking failure is reported.

### 4. Store Lightweight Cache Health Metadata

The app already stores system update metadata. It could also store:

- local vocabulary count per level
- last successful sync per level
- last failed sync per level

This would make debugging and future UI status easier.

### 5. Consider Delta Sync Later

Current sync replaces a full JLPT level when that level is updated. This is
simple and safe. If vocabulary grows large, a future server API could return
only changed/new/deleted word IDs, but that is not necessary yet.
