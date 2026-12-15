# Maintainer guide

## Open and verify

Open **Drift.code-workspace** in VS Code. Use **Terminal → Run Task** for the platform builds. The default test task runs `python3 tools/check.py` (Windows uses `py -3`). Run it from the repository root. It checks local downloads, archive contents, relative documentation links and route generation. It does not connect to a phone.

## Developer image pin

The iOS app downloads its developer disk image from a pinned commit of [doronz88/DeveloperDiskImage](https://github.com/doronz88/DeveloperDiskImage) and checks each file against a SHA-256 recorded in `apps/ios/Waypoint/Services/DeveloperImageStore.swift`. A mismatch discards the download instead of mounting it. To move to a newer image, set `revision` to the new commit hash and refresh all three digests in the same edit:

```sh
rev=<new commit hash>
base=https://raw.githubusercontent.com/doronz88/DeveloperDiskImage/$rev/PersonalizedImages/Xcode_iOS_DDI_Personalized
for f in Image.dmg Image.dmg.trustcache BuildManifest.plist; do
  curl -fsSL "$base/$f" | shasum -a 256 | sed "s|-|$f|"
done
```

Never point `revision` at a branch name. Testers who already fetched the old files get the new ones automatically, because a cached file only counts as present while its digest still matches.

Each platform's README covers its own prerequisites. To refresh packages on macOS, build the Mac app, verify Android signing and deliberately copy the approved APK to downloads/Drift-Android.apk. Stage intended source changes, then run `python3 tools/package.py` followed by `python3 tools/check.py`. The packager reads tracked source paths from Git and uses the working copies. Never include local pairing, signing or developer account files.

## First push

The prepared local repository has a main branch and an origin. If using the extracted ZIP, first initialize Git in the extracted project root.

```sh
git init -b main
git remote add origin https://github.com/DogeCloud0/Drift.git
git add .
git diff --cached --stat
git commit -m "Prepare Drift beta for four platforms"
```

Skip those commands in the prepared repository. Check the destination, then publish with **Source Control → Push** or the commands below.

```sh
git remote -v
git status
git push -u origin main
```

If the remote has new commits, fetch and review them first. Avoid force pushing. Download links target this owner's main branch and work after the first push. Forks should change the links.

## GitHub release

After pushing, open **Releases → Draft a new release**. Create tag **v0.1.0-beta.1** on main. Use **Drift • First public beta** as the title. Paste the release notes from CHANGELOG.md, attach all five files from downloads and mark it as a pre-release. Check the downloads in a signed-out browser.

Paste the contents of `downloads/SHA256SUMS` and the Android signing fingerprint into the release body as well. A checksum file committed beside the artifacts it describes cannot vouch for them on its own; one published in a release and repeated in the README at least has to be changed in several places at once. `tools/check.py` asserts the fingerprint still matches the key in the APK, so it fails loudly if a build is ever signed with a different key.

Keep the original Android signing key securely backed up outside Git. Android refuses an update signed by a different key, so losing it means every installed copy has to be uninstalled before it can be updated.
