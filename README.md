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
| `com.skeuse.sources` | Skeuse Sources | Adds the Victor Lobe, BigBoss (if missing), Classic Project (WebKit6) and HingedHooligan687 (FullDock) sources to `/etc/apt/sources.list.d/` and runs `apt-get update`. |
| `com.skeuse.mtwatch` | Skeuse Touch After Wake | Power-cycles the multitouch controller after backboardd or SpringBoard restarts. |
| `com.skeuse.fullscreen` | Skeuse Full-Screen Apps | Substrate tweak: iOS 6 apps use the whole 6s / 6s Plus panel (UIScreen swizzle + PR21 setFrame fix). |
| `com.skeuse.vibe` | Skeuse Taptic Vibe | Sends mediaserverd vibration requests to the 6s / 6s Plus Taptic Engine; adds libSkeuSE6sVibe.dylib to mediaserverd's DYLD_INSERT_LIBRARIES. |
| `com.skeuse.music` | Skeuse Music Cover Flow Fix | Prevents Cover Flow crashes in Music.app. |
| `com.skeuse.facetime` | Skeuse FaceTime Fix | Renewed device certificate support for FaceTime. |
| `com.skeuse.webkit6` | Skeuse WebKit6 | Metapackage: WebKit6 (`com.aronsz26.webkit6`), a modern WebKit engine for Safari. Used automatically unless Settings > Skeuse > Safari > "Use Skeuse's WebKit" is on. |
| `com.skeuse.fulldock` | Skeuse FullDock | Metapackage: FullDock (`com.example.fulldock`), stretches the iOS 6 glass dock to the screen edges on 6s / 6s Plus. |

Install order in Cydia: **Skeuse Sources** first (its postinst refreshes the
lists), then any of the others. Skeuse's own built-in WebKit ships with every
install either way (off by default; flip "Use Skeuse's WebKit" on to prefer it
over WebKit6) -- Web Port is retired, there is no separate package for it.

## Adding a package

1. Put the `.deb` in `debs/`.
2. Run `python3 tools/update_repo.py` (no dependencies). It regenerates
   `Packages`, `Packages.gz`, `Packages.bz2`, the checksum sections of
   `Release`, and the package list in `index.html`.
3. Commit and push. GitHub Pages serves the repo from the `main` branch.

## Building a package from source

Packages with sources in `src/<package>/` have a `build.sh` that writes the
`.deb` to `debs/`. `com.skeuse.mtwatch`, `com.skeuse.fullscreen`,
`com.skeuse.vibe`, `com.skeuse.music` and `com.skeuse.facetime` build from a
Skeuse checkout (the first two need the PR21 sources in `tools/`):

```sh
for p in mtwatch fullscreen vibe music facetime; do SKEUSE=/path/to/Skeuse src/com.skeuse.$p/build.sh; done
python3 tools/update_repo.py
```

`com.skeuse.sources`, `com.skeuse.webkit6` and `com.skeuse.fulldock` only
package maintainer scripts and control data, so they need nothing but
`dpkg-deb`:

```sh
for p in sources webkit6 fulldock; do src/com.skeuse.$p/build.sh; done
python3 tools/update_repo.py
```

Needs macOS Xcode command line tools and `dpkg-deb`.
