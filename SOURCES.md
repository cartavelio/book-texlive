# Upstream Sources

This archive repackages an unmodified subset of `/usr/local/texlive/2026` (`x86_64-linux`) from one immutable upstream TeX Live container image. No TeX engines, binaries, formats, macro packages, or font files are modified or recompiled.

## Pinned upstream image

- **Image reference:** `docker.io/texlive/texlive@sha256:540d736c78e2803cdd7b6a196bd21339c30185948db55e04e75a415959102ca8`
- **Architecture:** `linux/amd64` (`x86_64-linux`)
- **Created:** `2026-10-25T08:52:47.990006982Z`
- **Upstream recipe:** https://gitlab.com/islandoftex/images/texlive
- **TeX Live release:** TeX Live 2026 (`tlmgr` revision `80687`, `2026-10-18 13:24:31 +0200`)
- **Upstream TLPDB package count:** 5,247 installed packages (plus 2 installation metadata records `00texlive.config` and `00texlive.installation`)
- **Upstream installation flags:** `opt_install_docfiles:0`, `opt_install_srcfiles:0` (package documentation and source trees are omitted in the upstream image)

## Upstream TeX Live and CTAN source locations

- **TeX Live project:** https://tug.org/texlive/
- **TeX Live Subversion repository (exact package revisions listed in `LICENSES.tsv`):** https://tug.org/svn/texlive/trunk/Master/
- **TeX Live historic snapshots:** https://ftp.math.utah.edu/pub/tex/historic/systems/texlive/
- **CTAN package pages:** `https://ctan.org/pkg/<package>` and `https://ctan.org/tex-archive<ctan_path>` (per-package `ctan_path`, `revision`, `version`, `repository`, and `homepage` values are exported verbatim from `texlive.tlpdb` into `LICENSES.tsv`)

## Package selection and database records

- **Root manifest:** `packages.txt` (167 root packages)
- **Retained packages:** `MANIFEST.txt` (274 packages = transitive dependency closure of `packages.txt` for `x86_64-linux`, verified against `tlmgr info --only-installed --data name`)
- **TLPDB records inside archive:** 276 `name` entries (`MANIFEST.txt`'s 274 packages plus TeX Live's 2 installation metadata records `00texlive.config` and `00texlive.installation`)
- **Preserved prebuilt format:** `2026/texmf-var/web2c/luahbtex/lualatex.fmt` (retained byte-identical to the pinned upstream image: SHA-256 `950849e3f9c1aaa6bbe5bf266f70ed9725cf8f6f77b0826de03900420951e968`)

## Licence metadata notes

`LICENSES.tsv` exports the `catalogue-license` field from `texlive.tlpdb` for every retained package alongside `LICENSES/LICENSE.TL` and `LICENSES/LICENSE.CTAN`.

Some retained packages have an empty `catalogue-license` field in TeX Live's database:

- Platform binary subpackages (`*.x86_64-linux`), which correspond to their parent package in `LICENSES.tsv`
- `scheme-minimal` and `collection-basic` (meta-packages with no files of their own)
- `TLCore` infrastructure, engine, and hyphenation packages (`hyphen-*`, `latex-bin`, `luahbtex`, `texlive-*`, `texlive.infra`, `tlshell`), governed by TeX Live's distribution conditions (`LICENSES/LICENSE.TL`) and the individual file headers inside the package
- Small TeX support packages without a catalogue licence tag (`garuda-c90`, `norasi-c90`, `glyphlist`, `latexconfig`), whose individual notices remain in upstream CTAN/TeX Live source trees
