# Releasing

Releases are built by CI from a tag. There's no version commit: the tag is
the version.

## Cutting a release

1. Make sure `main` is green in CI.
2. Tag the commit on `main` and push the tag:

       git tag -a v0.9.2 -m "Black Site 13 0.9.2"
       git push origin v0.9.2

   `v1.0` means 1.0.0. A suffix such as `v1.0.0-rc2` makes a pre-release of
   1.0.0.
3. CI (`.github/workflows/ci.yml`) runs the tests, builds the Android APK with
   that version (and the matching Android versionCode), smoke-tests the
   exported game as a server (`--server`) on every map and mode, and creates a **draft** release
   with:
   - `blacksite13-<version>-android-arm64.apk` (only when the Android upload key secrets are set, see below)
   - `SHA256SUMS`

   Android is the only platform CI builds, so it is the only download a release
   carries. Desktop and web builds are made by hand with
   `tools/package_release.sh` and the Web preset.

   The notes start from `docs/release/notes-template.md` plus GitHub's list
   of merged pull requests.
4. Open the draft on the Releases page, write the "What's new" section and
   **Publish**.
5. Nothing else deploys: there is no Pages workflow in this repository yet, so
   the `site/` folder is not published from here. Turning that on (Pages →
   GitHub Actions, plus a workflow that builds the web export into `site/`) is
   still to do.

Re-running CI on the same tag replaces the draft's files.

## One-time setup: Android signing in CI

Without these secrets a tag's release has no APK (CI warns).
They're the Play **upload key** from `~/.local/share/blacksite13-keys/`; set
them yourself (never commit them):

    gh secret set ANDROID_UPLOAD_KEYSTORE_BASE64 < <(base64 -w0 ~/.local/share/blacksite13-keys/<upload keystore>.jks)
    gh secret set ANDROID_UPLOAD_KEY_ALIAS      # the GODOT_ANDROID_KEYSTORE_RELEASE_USER value
    gh secret set ANDROID_UPLOAD_KEY_PASSWORD   # the GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD value

The EOS secrets (online play) are already set.

### The signing key is permanent

CI signs every Android release with one key. The keystore's key alias is
whatever `ANDROID_UPLOAD_KEY_ALIAS` holds, and its certificate reads
`CN=Black Site 13, O=Lunavael Studios, C=EG`, valid until 2054.

Both of those names are inside the keystore, not in this repository: the
subject is part of the certificate that has already signed every install, and
changing it means a new key, which no phone that has the app could take as an
update. So the certificate keeps the studio name the key was made under until
the app moves to Play App Signing or is uninstalled everywhere. The alias can
be renamed with `keytool -changealias` without touching the certificate; then
update the secret. Its certificate SHA-256 is

    F5:D7:B8:B7:69:66:C3:74:E6:4D:2C:68:54:0F:00:74:B4:5A:2A:5D:D9:AC:03:69:4C:A2:38:B2:71:FB:67:61

A build signed with anything else cannot install over an existing install,
so that fingerprint is the thing to check when an update refuses to install.
The key itself lives only in the repository secrets above; a copy for the
owner is in Drive as "Black Site 13 Android signing key", and it is not in this
repository.

Losing the key means no phone that already has the app can take an update in
place: every later build would need an uninstall first, which wipes the
player's profile and settings. Keep the Drive copy.

## Building by hand

`tools/package_release.sh` (desktop and servers) and
`tools/android_release.sh` (signed APK) still build locally from
`project.godot`'s version, for testing a build before tagging.
