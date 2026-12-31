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
