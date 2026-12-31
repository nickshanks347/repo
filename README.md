# nickshanks347 depot

My personal Cydia repo.

Add this source in Cydia:

```
https://nickshanks347.github.io/repo/
```

[Add to Cydia](cydia://url/https://cydia.saurik.com/api/share#?source=https://nickshanks347.github.io/repo/)

## Adding a package

1. Put the `.deb` in `debs/`.
2. Run `python3 tools/update_repo.py` (no dependencies). It regenerates
   `Packages`, `Packages.gz`, `Packages.bz2`, the checksum sections of
   `Release`, and the package list in `index.html`.
3. Commit and push. GitHub Pages serves the repo from the `main` branch.

## Building a package from source

Packages with sources in `src/<package>/` have a `build.sh` that builds
from a Skeuse checkout and writes the `.deb` to `debs/`:

```sh
SKEUSE=/path/to/Skeuse src/com.skeuse.mtwatch/build.sh
python3 tools/update_repo.py
```

Needs macOS Xcode command line tools and `dpkg-deb`.
