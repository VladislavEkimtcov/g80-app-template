# Agent instructions: g80-app-template

You are turning this template into a G80 Apps app, or working on an app made from it. Follow these steps in
order; each ends with a check you can run. Do not skip a check, and do not report a step as done until its
check passes.

## 0. Know the ground

- The app runs on the car's head unit (32-bit x86 Linux, X11, cairo, 1280x627 window), started by the
  launcher from the owner's SD card or USB stick. It talks to the launcher on fd 3 (`g80app/1`); the SDK
  (`g80-platform/sdk/c/g80app.h`) does that for you.
- Repositories: this one (the app), `g80-platform` (SDK, toolchain, `g80card`, specs; clone it beside this
  one or set `G80_PLATFORM`), `g80-safety` (Park-position safety disclaimer library; clone it beside this
  one or set `G80_SAFETY`), a package source made from the `g80-source` template (where releases are
  listed). The desktop installer (`g80-installer`) puts listed apps on cards.
- Needs: macOS with `brew install llvm lld`, Python 3.9+. Nothing else.
- Contributing to someone else's app or to this template as a guest (not added to the repository): pull
  requests only, never a push to `main` (`CONTRIBUTING.md`).

## 1. Make the app yours (once)

```bash
python3 tools/new_app.py --id <id> --name "<Name>" --maintainer "<owner's name>" --description "<one line>"
```

- `<id>`: `^[a-z][a-z0-9_]{0,30}$`, unique among the owner's apps; it is the folder name on the card.
- Check: `hello.c` is gone, `<id>.c` exists, `app.json` has the id, name and `bin/<id>`.

## 2. Build and test

```bash
./test.sh && ./package.sh
```

- Check: `test.sh: all passed`; `symcheck OK`; `dist/<id>-<VERSION>.g80pkg` exists and
  `PYTHONPATH=$G80_PLATFORM/g80card python3 -m g80card check dist/*.g80pkg` exits 0.
- Look at the screenshots in `build/host/<id>/screens/run/*.png` (read them as images) after every visible
  change. The text must be readable at arm's length in a car: body text 30 px or more, titles 44 px or more.

## 3. Write the app

Change `<id>.c` and extend `test.sh`'s key script (`shot <name>`, `key <name> press [n]`,
`expect-title <text>`, `wait <ms>`; key names: `jog tune push tunepush up down left right ul ur dl dr back menu home seek+ seek-`;
see `g80-platform/specs/20_sdk.md`). Rules the launcher enforces or owners depend on:

1. **BACK**: go back one level; with nothing to go back to, call `g80_back_unhandled()` (the launcher closes
   the app). An app that ignores BACK is killed after 150 ms.
2. **Background**: in `on_bg`, stop timers and animation within 100 ms (use `G80_TIMER_BG` only for work that
   must go on). `on_quit`: save within 2 s, with `g80_write_atomic`.
3. **Files**: write only under `g80_save_path` / `g80_data_path` (the card's `Documents/<id>/`). Never write
   to the app's own folder or the head unit's disk.
4. **Driving**: nothing that needs reading or typing while the car moves; the owner uses it parked or as a
   passenger. Big targets for touch (at least 96 px), everything also works with the jog dial.
5. **Libraries**: only what the car has (`flags.sh target-xlibs`); the target build's `symcheck` proves it.
   Add `.c` files to `SRCS` in `build.sh`.
6. **Size**: set `min_free_mb` in `app.json` to what the app needs on the card at run time.

Check after each change: `./test.sh` passes and the screenshots show what you meant.

## 4. Versions

- `VERSION` (semver) is the package version owners see ("CarPlay: 1.1.0 → 1.2.0" in the installer). Raise
  it for every release: patch for fixes, minor for new features, major for anything an older launcher or
  older saved data cannot cope with.
- `app.json` `"version"` is the launcher protocol's app version (an integer); leave it unless the spec says.
- `package.cfg` `requires_core` = the oldest `g80.core` (launcher) the app needs; `media` = `sd,usb`, or `sd`
  only when the app needs the car's USB port for something else (as CarPlay does).

## 5. Release and list (only when the owner asks)

1. Set `VERSION`, run step 2's check, commit.
2. `git tag v$(cat VERSION) && git push origin main v$(cat VERSION)`. The release workflow refuses a tag
   that differs from `VERSION`. Check: `gh run list -w Release -L 1` ends `success` and the release has
   `<id>-<VERSION>.g80pkg`.
3. In the owner's source repository:
   `python3 tools/g80source.py add https://github.com/<owner>/<repo>/releases/download/v<VERSION>/<id>-<VERSION>.g80pkg`,
   then `python3 tools/g80source.py check`, commit, push. Its workflow signs and publishes the index. Check:
   `https://<owner>.github.io/<source repo>/index.json` lists the version.

## Never

- Commit firmware bytes or anything copied from the head unit, phone captures, pairing identities, keys or
  signing seeds.
- Push, tag or release without the owner asking.
- Put instructions for a person at the car in a document: anything that needs a human at the car runs as
  guided, timed on-screen steps (`g80-platform/docs/guided_cards.md`).
