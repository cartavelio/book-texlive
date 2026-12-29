# Book TeX Live

A fixed, pruned TeX Live 2026 (`x86_64-linux`) LuaLaTeX runtime tree (`/usr/local/texlive/2026`), packed as one reproducible `tar.gz` release archive. Builds can download one archive with one checksum instead of pulling and pruning a multi-gigabyte TeX Live image on every build.

TeX Live and its packages are not our work. They are made and maintained by the TeX Users Group, the TeX Live maintainers, CTAN package authors, and the Island of TeX container maintainers:

- **TeX Live:** https://tug.org/texlive/
- **CTAN:** https://ctan.org/
- **Upstream container image:** https://gitlab.com/islandoftex/images/texlive

If you only need TeX Live, please get it directly from TeX Live. They also have newer snapshots and full package sets.

## Contents

- `packages.txt`: root package list (167 packages, including LuaLaTeX, Babel language definitions, hyphenation patterns, split-level fractions via `xfrac`, and LuaTeX Unicode bidi support via `unibidi-lua` 1.1 and `luakeyval` 0.2)
- `MANIFEST.txt`: exact sorted list of all 274 retained packages resolved from `packages.txt` (excluding TeX Live's 2 installation metadata records `00texlive.config` and `00texlive.installation`, which remain in `tlpkg/texlive.tlpdb`)
- `LICENSES.tsv`: per-package category, TeX Live revision, version, catalogue licence, CTAN path, repository, homepage, and description exported directly from `texlive.tlpdb`
- `LICENSES/LICENSE.TL`, `LICENSES/LICENSE.CTAN`: verbatim TeX Live and CTAN distribution notices from the upstream image
- `SOURCES.md`: pinned upstream container digest, snapshot timestamp, source locations, and licence-field notes
- `SHA256SUMS`: SHA-256 checksums of the reproducible release archive and metadata files
- `build.sh`: offline reproducible build and verification script
- `.github/workflows/release.yml`: GitHub-hosted build, reproducibility check, and release workflow

The pruned `/usr/local/texlive/2026` tree (packed as `2026/...`) is published as the release archive `book-texlive-2026.10.25-1-linux-x86_64.tar.gz`.

## Build and reproducibility

`build.sh` runs strictly offline (`--network none`) against the single digest-pinned upstream image `docker.io/texlive/texlive@sha256:540d736c78e2803cdd7b6a196bd21339c30185948db55e04e75a415959102ca8` (`2026-10-25T08:52:47Z`) so no packages are mixed across snapshots.

Why `build.sh` prunes with TeX Live's own `TeXLive::TLPDB` Perl module instead of `tlmgr install` or `tlmgr remove`:

- `tlmgr install` against live CTAN cannot reproduce a pinned mid-year `2026-10-25` snapshot after CTAN advances.
- `tlmgr remove --no-depends-at-all --force` on 4,974 packages rebuilds a full hash of all files across all remaining packages for every single removal (`TLPDB::remove_package`), taking an extrapolated ~35 minutes, whereas loading the same `TeXLive::TLPDB` object once in memory computes the file union in one pass (~16 seconds) and saves the identical pruned `texlive.tlpdb`.

After pruning, `build.sh` runs `LC_ALL=C mktexlsr`, checks that `lualatex.fmt` is byte-identical to the upstream image, confirms `tlmgr info --only-installed --data name` matches `MANIFEST.txt`, compiles a LuaLaTeX document loading `fontspec`, `unibidi-lua`, `luakeyval`, and `xfrac`, and writes a deterministic archive (`tar --sort=name --mtime='UTC 2026-10-25 08:52:47' --owner=0 --group=0 --numeric-owner | gzip -n -9`).

To rebuild and verify checksums locally:

```sh
./build.sh --verify
```

## Licence

The included packages are distributed under their respective upstream open-source and free-software licences as recorded in `LICENSES.tsv`, `LICENSES/LICENSE.TL`, and `LICENSES/LICENSE.CTAN`. Package documentation and source trees (`texmf-dist/doc`, `texmf-dist/source`) are omitted as in the upstream image (`opt_install_docfiles:0`, `opt_install_srcfiles:0`); corresponding upstream source revisions are indexed in `SOURCES.md` and `LICENSES.tsv`.

A release is never changed afterwards. Other package sets or upstream snapshots get a new release.
