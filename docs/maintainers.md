# Maintainer guide

## Open and verify

Open **Drift.code-workspace** in VS Code. Use **Terminal → Run Task** for the platform builds. The default test task runs `python3 tools/check.py` (Windows uses `py -3`). Run it from the repository root. It checks local downloads, archive contents, relative documentation links and route generation. It does not connect to a phone.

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

After pushing, open **Releases → Draft a new release**. Create tag **v0.1.0-beta.1** on main. Use **Drift • First public beta** as the title. Paste the release notes from CHANGELOG.md, attach all five files from downloads and mark it as a pre-release. Check the downloads in a signed-out browser. Keep the original Android signing key securely backed up outside Git for future updates.
