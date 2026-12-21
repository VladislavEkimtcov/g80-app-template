# g80-app-template

Start a new app for the **G80 Apps** launcher (2017-2020 Genesis G80, 9.2-inch screen). The template is
a small working app ("Hello": count with the jog dial, BACK closes it) with everything a real app needs:
the build for the car, a headless test with screenshots, packaging, CI, and a release workflow that publishes
the `.g80pkg` that a package source lists.

![Hello](docs/hello.png)

## Five steps

1. **Use this template → Create a new repository** (for example `g80-app-weather`), then clone it next to
   `g80-platform`:

   ```bash
   git clone https://github.com/VladislavEkimtcov/g80-platform
   git clone https://github.com/VladislavEkimtcov/g80-safety
   git clone https://github.com/<you>/g80-app-weather && cd g80-app-weather
   ```

2. Make it yours:

   ```bash
   python3 tools/new_app.py --id weather --name "Weather" --maintainer "Your Name" --description "Today's weather."
   ```

3. Build and test (macOS; the first run builds the platform and fetches the car's system libraries once):

   ```bash
   brew install llvm lld
   ./test.sh          # headless run + screenshots in build/host/<id>/screens/, then the car build
   ./package.sh       # dist/<id>-<version>.g80pkg
   ```

4. Write your app in `<id>.c` (the SDK: `g80-platform/sdk/c/g80app.h`, the launcher's rules:
   `g80-platform/specs/30_launcher.md`). Keep `test.sh` passing.

5. Release: set `VERSION`, commit, `git tag v<VERSION> && git push origin main v<VERSION>`. The release
   workflow tests, packages and attaches `<id>-<VERSION>.g80pkg` to the GitHub Release. List it in a package
   source (your own, from the [`g80-source`](https://github.com/VladislavEkimtcov/g80-source) template):
   `python3 tools/g80source.py add <release asset URL>`. Owners add your source in **G80 Apps → Sources**.

Agents: follow [AGENTS.md](AGENTS.md), which has the same steps with the checks and rules spelled out.

Licence: MIT (`new_app.py` puts your name in `LICENSE`).
