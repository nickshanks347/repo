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
| `com.skeuse.sources` | Skeuse Sources | Adds the lululab, Victor Lobe and (if missing) BigBoss sources to `/etc/apt/sources.list.d/` and runs `apt-get update`. |
| `com.skeuse.extras` | Skeuse Extras | Metapackage: `com.skeuse.mtwatch` + Veteris (`com.victorlobe.veteris`). |
| `com.skeuse.webport` | Skeuse Web Port | Metapackage: AppList + Web Port (`me.lululab.wk`). Needs Skeuse Sources first. |
| `com.skeuse.mtwatch` | Skeuse Touch After Wake | Power-cycles the multitouch controller after backboardd or SpringBoard restarts. |

Install order in Cydia: **Skeuse Sources** first (its postinst refreshes the
lists), then **Skeuse Extras** and/or **Skeuse Web Port**.

## Adding a package

1. Put the `.deb` in `debs/`.
2. Run `python3 tools/update_repo.py` (no dependencies). It regenerates
   `Packages`, `Packages.gz`, `Packages.bz2`, the checksum sections of
   `Release`, and the package list in `index.html`.
3. Commit and push. GitHub Pages serves the repo from the `main` branch.

## Building a package from source

Packages with sources in `src/<package>/` have a `build.sh` that writes the
`.deb` to `debs/`. `com.skeuse.mtwatch` builds from a Skeuse checkout:

```sh
SKEUSE=/path/to/Skeuse src/com.skeuse.mtwatch/build.sh
python3 tools/update_repo.py
```

`com.skeuse.sources`, `com.skeuse.extras` and `com.skeuse.webport` only
package maintainer scripts and control data, so they need nothing but
`dpkg-deb`:

```sh
for p in sources extras webport; do src/com.skeuse.$p/build.sh; done
python3 tools/update_repo.py
```

Needs macOS Xcode command line tools and `dpkg-deb`.
