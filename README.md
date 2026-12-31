# nickshanks347 depot

My personal Cydia repo.

Add this source in Cydia:

```
https://nickshanks347.github.io/repo/
```

[Add to Cydia](cydia://url/https://cydia.saurik.com/api/share#?source=https://nickshanks347.github.io/repo/)

## Packages

| Package | Name | What it does |
| --- | --- | --- |
| `com.skeuse.sources` | Skeuse Sources | Adds the Victor Lobe and (if missing) BigBoss sources to `/etc/apt/sources.list.d/` and runs `apt-get update`. |
| `com.skeuse.extras` | Skeuse Extras | Metapackage: `com.skeuse.mtwatch` + Veteris (`com.victorlobe.veteris`). |
| `com.skeuse.mtwatch` | Skeuse Touch After Wake | Power-cycles the multitouch controller after backboardd or SpringBoard restarts. |
| `com.skeuse.fullscreen` | Skeuse Full-Screen Apps | Substrate tweak: iOS 6 apps use the whole 6s / 6s Plus panel (UIScreen swizzle + PR21 setFrame fix). |
| `com.skeuse.vibe` | Skeuse Taptic Vibe | Sends mediaserverd vibration requests to the 6s / 6s Plus Taptic Engine; adds libSkeuSE6sVibe.dylib to mediaserverd's DYLD_INSERT_LIBRARIES. |

Install order in Cydia: **Skeuse Sources** first (its postinst refreshes the
lists), then **Skeuse Extras**.

Web Port (`me.lululab.wk` from lululab.net) is not a Cydia source here: Cydia's
reload hangs on that repo. It is installed over SSH with apt instead.

## Adding a package

1. Put the `.deb` in `debs/`.
2. Run `python3 tools/update_repo.py` (no dependencies). It regenerates
   `Packages`, `Packages.gz`, `Packages.bz2`, the checksum sections of
   `Release`, and the package list in `index.html`.
3. Commit and push. GitHub Pages serves the repo from the `main` branch.

## Building a package from source

Packages with sources in `src/<package>/` have a `build.sh` that writes the
`.deb` to `debs/`. `com.skeuse.mtwatch`, `com.skeuse.fullscreen` and
`com.skeuse.vibe` build from a Skeuse checkout (the latter two need the PR21
sources in `tools/`):

```sh
for p in mtwatch fullscreen vibe; do SKEUSE=/path/to/Skeuse src/com.skeuse.$p/build.sh; done
python3 tools/update_repo.py
```

`com.skeuse.sources` and `com.skeuse.extras` only package maintainer scripts
and control data, so they need nothing but `dpkg-deb`:

```sh
for p in sources extras; do src/com.skeuse.$p/build.sh; done
python3 tools/update_repo.py
```

Needs macOS Xcode command line tools and `dpkg-deb`.
