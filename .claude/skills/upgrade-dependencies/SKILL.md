---
name: upgrade-dependencies
description: Upgrade every dependency that can be upgraded now in one PR - list what `dart pub upgrade --major-versions --tighten` would change, read each package's changelog, source diff, and upstream git log, explain every change and the planned responses to the user, then upgrade, regenerate code, verify the affected flows on a device, and take the PR to merge. Use when the user asks to upgrade, update, or bump the dependencies or packages.
---

# Upgrade Dependencies

Each run upgrades every dependency that can be upgraded now, in one PR, and ends after the user merges it and the worktree is cleaned up.

Read `../dependabot/references/troubleshooting.md` when anything fails or looks off; it lists the problems met while updating dependencies so far and how they were solved. Add new entries there.

## Rules

- Run every check that applies. A long check runs in the background; it is never a reason to skip one.
- Look things up before asserting them. Read the package source, upstream docs, or the web for platform facts, error causes, and service status. When something blocks the lookup, say what blocked it and ask.
- Explain what changed before any work. Steps 1–3 only read; the worktree, the upgrade, fixes, and checks start after the user agrees to the responses explained in step 3.
- Fix every problem found while upgrading in this PR, including problems that predate it, so the PR is mergeable when you report.
- Ask before changing global tools (`dart pub global activate`, SDKs, system images) or deleting anything outside the worktree.
- Start from a clean state. Worktrees, branches, and uncommitted changes left by an earlier session are never reused: report them to the user and create a new worktree after the user has them removed.
- Run commands in the background by default, each with a `timeout` sized to the job. Never wait on one in the foreground; the completion notification brings you back.
- Report only after the PR's CI has finished, with the result of every check.

## 1. List what can be upgraded

From the main checkout on an up-to-date `main`:

```bash
fvm dart pub upgrade --major-versions --tighten --dry-run
```

The output lists every pubspec constraint that would change and every package in `pubspec.lock` that would change, transitive ones included. `--tighten` raises the lower bounds in every workspace pubspec to the resolved versions; `--major-versions` also takes new major versions the current constraints exclude.

Then read each `FIXME` in the pubspecs (`grep -rn FIXME --include=pubspec.yaml .`). Each one names the condition for removing its override or constraint. Check whether the condition is met now, by reading the package versions on pub.dev or in the pub cache. A met condition adds its removal to this upgrade.

## 2. Read what changed

For each package that changes, including transitive ones:

- Read the CHANGELOG entries for every version in between.
- Diff the package source. Old versions are in the pub cache from `main`; download missing new versions into the cache with `fvm dart pub cache add <pkg> --version <new>`:

  ```bash
  cd ~/.pub-cache/hosted/pub.dev && diff -ru <pkg>-<old> <pkg>-<new>
  ```

  Read `lib/`, `pubspec.yaml` (SDK and Flutter constraints), and the native side (`ios/`, `darwin/`, `Package.swift`, `android/`, `build.gradle`).

- Read the upstream git log between the two release tags to find the pull requests behind each change: `gh api repos/<owner>/<repo>/compare/<old-tag>...<new-tag> --jq '.commits[].commit.message'`. The repository is in the package's `pubspec.yaml` (`repository` or `homepage`).
- For packages with native code, read upstream docs or source as well (`gh api repos/<owner>/<repo>/contents/<path>`).

Then map the changes onto this app:

- Find usages: `grep -rn 'package:<pkg>' --include='*.dart' packages`, and the specific APIs that changed.
- Compare new SDK minimums with `.fvmrc` (CI uses `.fvmrc` too).
- Check changes to how the app looks with the golden tests in `packages/app/test/golden`, never on a device. Find the goldens of the screens each change draws. When a screen the change draws has no golden, add one in this PR, following `.claude/rules/testing.md`.
- Decide the device checks from the changes that alter runtime behavior. Each check is an app flow that runs the changed code and that `melos run test` does not cover, such as navigation between real screens. When no change alters runtime behavior in a flow the app uses, there are no device checks. Examples:
  - `riverpod` fixing how paused subscriptions resume: open a screen over home and go back
  - `go_router` changing redirects: the navigation that goes through a redirect
  - `flutter_local_notifications` changing scheduling: scheduling and showing a reminder
- Check on one platform when the changed code has no platform-specific side, such as a pure Dart package; check both when the change is in native code or differs per platform.
- Combine the checks: one flow that runs the changed code of several packages covers them all.
- Run E2E only when its scenario goes through one of those flows.

## 3. Explain the changes and agree on the responses

Write in Japanese, one section per package:

- **変更内容**: every change between the two versions, whether or not it affects this app: new APIs, deprecations, behavior changes, bug fixes, new lint rules, constraint changes, native changes. Cite the changelog entry or upstream pull request for each.
- **このアプリへの影響**: the usages each change touches, or why it touches none.

Then list the responses this upgrade needs, each with what will be changed and why: code changes for deprecations or behavior changes, adopting new lint rules or APIs, and the `FIXME` removals found in step 1. When none is needed, say so.

List the goldens expected to change and the goldens to add, each with the change that draws it. Then list the device checks decided in step 2, each with the flow, the platform, and the packages it covers.

Wait for the user to agree on the responses before going on to step 4.

## 4. Prepare a worktree

```bash
df -h /System/Volumes/Data      # builds need several GB free
git worktree list               # a worktree left over from an earlier session: report it and stop
wtp add -b build/upgrade-dependencies-<YYYY-MM-DD>
```

`.wtp.yml` copies the git-ignored config files from the main checkout and runs `fvm install` and `fvm flutter pub get`. Work in the new worktree under `../worktrees/` from here on. Add `--no-select` to every `melos run`.

## 5. Upgrade and regenerate code

```bash
fvm dart pub upgrade --major-versions --tighten
```

Check that the result matches the dry-run of step 1.

A package under `dependency_overrides` resolves without checking the constraints other packages put on it, so the upgrade can take a version that does not work with the overridden one. For each override, read every package in `pubspec.lock` that depends on it and check that the overridden version is within each constraint. Where one is not, raise the override to a version that every package accepts, after checking that the packages outside their constraint do not use the APIs that changed, and update its `FIXME`.

Then make the responses agreed in step 3 and regenerate:

```bash
fvm dart run melos run gen --no-select
fvm dart run melos run slang --no-select
git status --porcelain
```

A change limited to the `Built on` timestamp in `strings.g.dart` is noise: restore it with `git checkout --`. Any other diff is part of the PR.

## 6. Verify

Run from the worktree root:

```bash
fvm dart analyze                                   # No issues found!
fvm dart run melos run format:ci --no-select
fvm dart run melos run test --no-select            # every package passes
fvm dart run melos run test:ci:macos --no-select   # golden tests and the other tests that need macOS
```

Golden tests fail where the upgrade changes how a screen looks. Check that only the goldens listed in step 3 fail and that each failure image (`packages/app/test/golden/pages/failures`) shows only the expected change. Then update them with `fvm dart run melos run golden:update --no-select`, rerun the golden tests, and use the old and new images as the PR's Image Differences.

Device checks agreed in step 3, from `packages/app`:

- Other projects use simulators and emulators on this machine. Boot your own device, pass its id to every command (`-d <udid>`, `adb -s <id>`), and leave every other device untouched. Commands without a device id (`simctl shutdown all`, `adb kill-server`) are off limits.
- iOS simulator, debug, on the newest iOS runtime: `fvm flutter run -d <udid> --debug --dart-define-from-file=dart_defines/dev.env`
- Android emulator, debug: `fvm flutter run -d <id> --debug --dart-define-from-file=dart_defines/dev.env`; trust the run only after the install succeeds. Never use `adb uninstall` or `flutter install`.
- Build one platform at a time.
- The connected iPhone runs release builds only; use it when the user asks or when a change needs a real device.
- Exercise only the agreed flows, and watch the console for exceptions and deprecation warnings.
- Each flow takes the shortest path that runs the changed code, and checks only the result after it that the change affects. Skip results another flow already checks.
- Read the screen with `axe describe-ui`. Take a screenshot only where `describe-ui` cannot read the screen (system pickers, share sheets) or for the final result of each flow, shrunk with `sips -Z 600`.
- E2E, when agreed: `patrol test -t patrol_test/example_test.dart --device <udid> --dart-define-from-file=dart_defines/dev.env`
- Release builds, only when the upgrade has a change that behaves differently in release: native code (`ios/`, `android/`, `Package.swift`, `build.gradle`), build settings or SDK constraints, or packages for code generation or compilation:

  ```bash
  fvm flutter build ios --release --no-codesign --dart-define-from-file=dart_defines/prod.env
  fvm flutter build apk --release --dart-define-from-file=dart_defines/prod.env
  ```

- After every iOS build, `git status --porcelain` must stay clean, and the two `Package.resolved` copies must be identical:

  ```bash
  cmp packages/app/ios/Runner.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved \
      packages/app/ios/Runner.xcworkspace/xcshareddata/swiftpm/Package.resolved
  ```

- Shut down every simulator and emulator you booted. Leave devices that were running before you started.

## 7. Create the PR

Commit everything in one commit with the message `build(deps): upgrade dependencies` and push. Later fixes go in new commits; the PR is squash-merged.

Write the PR body from `.github/pull_request_template.md` and `.claude/rules/pull-requests.md`. Under What's Done, list every package that changed as `name old → new`, direct dependencies first, then transitive ones, followed by the responses made. Check the title and body with `ai-slop:slop-audit` before creating the PR, then:

```bash
gh pr create --title "build(deps): upgrade dependencies" --body-file <file>
```

Then wait for CI in the background and read every check's final state:

```bash
gh pr checks <N> --watch --fail-fast   # run with a timeout of about 30 minutes
gh pr checks <N>
```

A check that is still running is not a pass. Fix failures in this run, committing and pushing each fix.

## 8. Report to the user

Write in Japanese. Start with the conclusion: whether the PR can be merged as is. Then:

- **上げたもの**: every package and its versions
- **対応したこと**: each response agreed in step 3 and the resulting diff
- **自動生成**: what was regenerated and the resulting diff
- **確認したこと**: each check and its result, with screenshot paths
- **ついでに見つけたこと**: problems found on the way, and how they were handled
- Add a Japanese version of the PR title and body.

## 9. After the merge

Wait for the user to say the PR is merged, then confirm it and clean up from the main checkout:

```bash
gh pr view <N> --json state --jq .state   # MERGED
git checkout main
git pull --rebase origin main
gh poi
git worktree remove ../worktrees/build/upgrade-dependencies-<YYYY-MM-DD>
git worktree list
```
