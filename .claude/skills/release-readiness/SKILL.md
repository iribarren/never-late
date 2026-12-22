---
name: release-readiness
description: "Trigger: release check, ready to release, prepare a release, store submission. Walk the release checklist of an app that carries ads or is sold, and report every blocker. Builds, signs and publishes nothing."
---

# Release readiness

Claude prepares and checks. **The user signs, uploads and publishes**: the global guard blocks publish commands, tag pushes and store uploads.

Work through every line. Report each as done, blocker or not applicable, with the file or command that shows it. Never mark a line done from memory.

## Legal and store

- The privacy policy matches what the app collects today, and the app links to it.
- The store's data-safety answers match the manifest, the SDKs and the network calls. List each permission and SDK with its reason.
- `docs/third-party.md` has every dependency, font, image, data set and source, each with terms that allow this kind of release and the date they were read.
- The licences screen, or the shipped notices file, lists them all.
- With ads: no ad or analytics SDK starts before consent, and declining still leaves a working app.
- With accounts: a person can delete the account and its data from inside the app.
- With purchases: buying, restoring and refunding were each tried with a test account, and the app works when the store cannot be reached.

## Data

- A fresh install works.
- An upgrade from the last released version keeps every piece of data: the migration test for that step passes.
- Backup and restore work across the upgrade, when the app has them.

## Build

- The version name and code are higher than the last release, and the changelog has the entry.
- Code shrinking is on for the release build, and the release build was run, not only the debug one.
- No debug switch, test endpoint, local network address or verbose log is left in the release build.
- A secrets scan of the repository and of the built package is clean.
- Signing material is outside the repository.

## Hand over

End with the list of blockers, then the exact commands the user runs to sign, upload and publish.
