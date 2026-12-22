#!/bin/sh
# The gate: the unit tests pass and the instrumented source set compiles. Run it once, from the
# repository root, before committing a change to code. The reasons are in docs/agents/workflow.md.
set -eu
exec timeout 600 ./gradlew :app:testDebugUnitTest :app:compileDebugAndroidTestKotlin --console=plain
