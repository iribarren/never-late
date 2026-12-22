#!/bin/sh
# Hook: PostToolUse (Edit|Write). Prints one reminder when an edited file carries a documentation
# or review duty. Prints nothing for any other file.
f=$(sed -n 's/.*"file_path"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -n 1)
say() {
  printf '{"hookSpecificOutput":{"hookEventName":"PostToolUse","additionalContext":"[doc-guard] %s"}}\n' "$1"
}
case "$f" in
  */AndroidManifest.xml)
    say "Manifest edited: a new permission or exported component is high-risk. It needs the user's agreement and a review." ;;
  */app/schemas/*) ;;
  *Entity.kt|*Dao.kt|*/NeverLateDatabase.kt)
    say "Room code edited: a schema change bumps the version, ships a hand-written Migration, commits app/schemas/N.json and adds a MigrationTestHelper test." ;;
  */backend/src/main/*|*Dto.kt|*Api.kt)
    say "API code edited: docs/api/contract.md changes first, in the same change, and both sides follow it." ;;
  *compose*.yml|*compose*.yaml|*Dockerfile*)
    say "Infrastructure file edited: check backend/README.md." ;;
esac
exit 0
