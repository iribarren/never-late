# Development environment

Reference for agents and developers, moved out of `CLAUDE.md` on 2026-12-22. The rules are in [`AGENTS.md`](../../AGENTS.md); this file has the detail and the reasons.

## Development

- **JDK: the system one (25).** Both builds run on the JDK the machine ships — nothing is pinned by
  hand. A plain `./gradlew` just works, in the app build and in `backend/` alike. Do **not** set
  `org.gradle.java.home`, and do **not** pass `JAVA_HOME=` per command: it is easy to forget on one
  invocation, and every change of value makes Gradle fork a fresh 2 GB daemon, discarding warm caches.

  > This used to be the opposite rule ("JDK 21 — and only 21", pinned via `org.gradle.java.home` to
  > the Android Studio JBR), because Gradle 8.x aborts on a JDK 25 with an inscrutable
  > `IllegalArgumentException: 25.0.3` before any build logic runs. The Gradle 9 / AGP 9 upgrade
  > removed that constraint and the pin along with it — see
  > `docs/specs/2026-08-17-gradle9-agp9-jdk25.md`. If you are on a machine that still has that line
  > in `~/.gradle/gradle.properties`, delete it.

- **Build toolchain:** Gradle **9.5.0** (both wrappers), AGP **9.3.0**, Kotlin **2.3.20** (app) /
  **2.3.21** (backend), KSP **2.3.11**, Hilt **2.60.1**. AGP 9's **built-in Kotlin** is on, so
  `org.jetbrains.kotlin.android` is *not* applied by hand in any `plugins {}` block — AGP supplies it.
  Kotlin compiler options live in a top-level `kotlin { compilerOptions { … } }` block; the old
  `android { kotlinOptions { … } }` DSL no longer exists. The **configuration cache is deliberately
  off** (see `gradle.properties`).
- **Android SDK:** `~/Android/Sdk` (configured in `local.properties` via `sdk.dir`).
- **SDK config:** `compileSdk = 36`, `targetSdk = 36`, `minSdk = 24`.
- Extra SDK packages/licenses: `~/Android/Sdk/cmdline-tools/latest/bin/sdkmanager`.

```bash
# Build the debug APK
./gradlew :app:assembleDebug

# Install the debug build on a running device/emulator
./gradlew :app:installDebug

# Unit tests (JVM) and instrumented tests (needs a running emulator).
# Agents invoke these with a `timeout` prefix and no JAVA_HOME — see Build & test execution.
./gradlew :app:testDebugUnitTest
./gradlew :app:connectedDebugAndroidTest

# A single test class — the scoped form agents use while iterating
./gradlew :app:testDebugUnitTest --tests "com.neverlate.domain.tasks.TaskListShapingTest"

# Launch the installed app
adb shell am start -n com.neverlate/.MainActivity
```

Alternatively, open the project in **Android Studio** (`~/android-studio/bin/studio.sh`) and use
the Run button.

| Target | How to run |
|--------|-----------|
| Android emulator | `~/Android/Sdk/emulator/emulator -avd Nexus_5X_API_29_x86 &` then `adb wait-for-device` |

### Backend

The backend is a separate Gradle project under `backend/` with its own `docker compose` (backend +
Postgres). Secrets (JWT signing key, DB credentials) come from **environment variables** — never
committed. See `backend/README.md` for the authoritative run/smoke steps.

```bash
# Start the backend + Postgres for local dev (from backend/)
cd backend && docker compose up --build

# The emulator reaches the host backend at http://10.0.2.2:8080 (see docs/api/contract.md)
```

#### Testing on a physical device

The app's backend base URL is a `BuildConfig` field (`BuildConfig.BACKEND_BASE_URL`, wired in
`app/build.gradle.kts` and read by `BackendNetwork.DEFAULT_BACKEND_BASE_URL`) fed from a
`neverlate.backendBaseUrl` property in **`local.properties`** (git-ignored — never put a personal
IP/URL in a tracked file). With no property set it defaults to `http://10.0.2.2:8080/`, so the
emulator flow needs no configuration at all.

To run the debug app on a **physical device**, add one line to your own `local.properties` (create
the file if you don't have one) and pick one of:

- **Recommended — USB / `adb reverse`:** connect the phone via USB, then:

  ```bash
  adb reverse tcp:8080 tcp:8080
  ```

  and set:

  ```properties
  neverlate.backendBaseUrl=http://localhost:8080/
  ```

  `localhost` is already in the debug-only cleartext allowlist
  (`app/src/debug/res/xml/network_security_config.xml`), so **no manifest/config change is
  needed** for this path.

- **Alternative — Wi-Fi / LAN IP:** set your PC's LAN IP instead:

  ```properties
  neverlate.backendBaseUrl=http://192.168.x.x:8080/
  ```

  This requires: the backend listening on `0.0.0.0` (not just `localhost`), port 8080 open on the
  host firewall, and the phone on the **same Wi-Fi network**. It also requires adding that same LAN
  IP as a `<domain>` entry to the debug-only
  `app/src/debug/res/xml/network_security_config.xml` — a per-developer edit; do not commit your
  real IP there, and never copy this exception into the release manifest.

Rebuild/reinstall after changing `local.properties` (Gradle only re-reads it on a new build).
