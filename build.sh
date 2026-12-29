#!/usr/bin/env bash
# Build (and optionally verify) the reproducible pruned TeX Live 2026 runtime archive
# from a single digest-pinned upstream TeX Live image.
#
# Usage:
#   ./build.sh [--out DIR] [--version TAG] [--verify] [--skip-pull]
set -euo pipefail

UPSTREAM_IMAGE="docker.io/texlive/texlive@sha256:540d736c78e2803cdd7b6a196bd21339c30185948db55e04e75a415959102ca8"
ARCHIVE_MTIME="UTC 2026-10-25 08:52:47"
DEFAULT_VERSION="2026.10.25-1"

script_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)
out_dir="$script_dir/dist"
version="$DEFAULT_VERSION"
verify=false
skip_pull=false

while [[ $# -gt 0 ]]; do
  case "$1" in
    --out)
      out_dir=$2
      shift 2
      ;;
    --version)
      version=$2
      shift 2
      ;;
    --verify)
      verify=true
      shift
      ;;
    --skip-pull)
      skip_pull=true
      shift
      ;;
    -h|--help)
      sed -n '2,6p' "$0"
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 2
      ;;
  esac
done

archive_name="book-texlive-${version}-linux-x86_64.tar.gz"
mkdir -p "$out_dir"
out_dir=$(cd "$out_dir" && pwd -P)

if [[ $skip_pull == false ]]; then
  docker pull "$UPSTREAM_IMAGE" >/dev/null
fi

docker run --rm --network none -i \
  -v "$script_dir/packages.txt:/input/packages.txt:ro" \
  -v "$out_dir:/out" \
  --entrypoint bash "$UPSTREAM_IMAGE" -s "$archive_name" "$ARCHIVE_MTIME" <<'INNER'
set -euo pipefail
archive_name=$1
archive_mtime=$2
export LC_ALL=C
export TZ=UTC

root=/usr/local/texlive/2026
fmt_path="$root/texmf-var/web2c/luahbtex/lualatex.fmt"
before_fmt_sha=$(sha256sum "$fmt_path" | awk '{print $1}')

PERL_HASH_SEED=0 PERL_PERTURB_KEYS=0 \
perl -I"$root/tlpkg" -Mstrict -Mwarnings -MTeXLive::TLPDB -e '
  my ($root, $manifest_path, $out_dir) = @ARGV;
  my $tlpdb = TeXLive::TLPDB->new(root => $root)
    or die "Failed to load texlive.tlpdb from $root\n";

  open my $fh, "<", $manifest_path or die "Cannot open $manifest_path: $!\n";
  my @queue;
  while (my $line = <$fh>) {
    $line =~ s/#.*//;
    $line =~ s/^\s+|\s+$//g;
    push @queue, $line if length $line;
  }
  close $fh;
  die "Empty package manifest: $manifest_path\n" unless @queue;

  my %keep;
  while (@queue) {
    my $name = pop @queue;
    next if $keep{$name};
    my $tlp = $tlpdb->get_package($name)
      or die "Requested or required TeX package absent from snapshot: $name\n";
    $keep{$name} = 1;
    for my $dep ($tlp->depends) {
      next if $dep =~ /^(?:opt_|setting_)/;
      $dep =~ s/\.ARCH$/.x86_64-linux/;
      push @queue, $dep unless $keep{$dep};
    }
  }

  my %keep_files;
  my @all_pkgs = sort $tlpdb->list_packages;
  for my $name (@all_pkgs) {
    next unless $keep{$name} || $name =~ /^00texlive\./;
    my $tlp = $tlpdb->get_package($name);
    for my $f ($tlp->all_files) {
      $keep_files{$f} = 1;
    }
  }

  for my $name (@all_pkgs) {
    next if $keep{$name} || $name =~ /^00texlive\./;
    my $tlp = $tlpdb->get_package($name);
    for my $f ($tlp->all_files) {
      next if $keep_files{$f};
      my $full = "$root/$f";
      if (-l $full || -e $full) {
        unlink $full or die "unlink $full: $!\n";
      }
    }
    for my $suffix ("", ".doc", ".source") {
      my $obj = "$root/tlpkg/tlpobj/$name$suffix.tlpobj";
      unlink $obj if -e $obj || -l $obj;
    }
    $tlpdb->remove_tlpobj($name);
  }

  $tlpdb->save or die "Failed to save pruned texlive.tlpdb\n";

  open my $lic, ">", "$out_dir/LICENSES.tsv" or die "write LICENSES.tsv: $!\n";
  print $lic "package\tcategory\trevision\tversion\tlicense\tctan_path\trepository\thomepage\tshortdesc\n";
  open my $man, ">", "$out_dir/MANIFEST.txt" or die "write MANIFEST.txt: $!\n";
  for my $name (sort keys %keep) {
    print $man "$name\n";
    my $tlp = $tlpdb->get_package($name);
    my $cat = $tlp->cataloguedata // {};
    my @row = (
      $name,
      $tlp->category // "",
      $tlp->revision // "",
      $cat->{"version"} // "",
      $cat->{"license"} // "",
      $cat->{"ctan"} // "",
      $cat->{"contact-repository"} // "",
      $cat->{"contact-home"} // "",
      $tlp->shortdesc // "",
    );
    s/[\t\r\n]+/ /g for @row;
    print $lic join("\t", @row) . "\n";
  }
  close $man;
  close $lic;
' "$root" /input/packages.txt /out

rm -rf "$root/tlpkg/backups" "$root/texmf-var"/*-cache
find "$root/texmf-var/web2c" -name '*.fmt' ! -path "$fmt_path" -delete
find "$root/texmf-var/web2c" -name '*.log' ! -path "$root/texmf-var/web2c/luahbtex/lualatex.log" -delete
find "$root/texmf-dist" -depth -type d -empty -delete
LC_ALL=C mktexlsr >/dev/null

# Verify format preservation and absence of doc/source trees before archiving.
after_fmt_sha=$(sha256sum "$fmt_path" | awk '{print $1}')
[[ $before_fmt_sha == "$after_fmt_sha" ]] || { echo "lualatex.fmt digest changed" >&2; exit 1; }

doc_src=$(find "$root/texmf-dist/doc" "$root/texmf-dist/source" -type f 2>/dev/null | wc -l || true)
[[ ${doc_src:-0} -eq 0 ]] || { echo "Unexpected doc/source files remain: $doc_src" >&2; exit 1; }

cp "$root/LICENSE.TL" /out/LICENSE.TL
cp "$root/LICENSE.CTAN" /out/LICENSE.CTAN

tar --sort=name \
  --mtime="$archive_mtime" \
  --owner=0 --group=0 --numeric-owner \
  -C /usr/local/texlive -cf - 2026 | gzip -n -9 > "/out/$archive_name"

# Smoke-test the produced archive by extracting it cleanly into an isolated tree.
mkdir -p /tmp/verify-tl /tmp/smoke
tar -xzf "/out/$archive_name" -C /tmp/verify-tl --no-same-owner
vbin="/tmp/verify-tl/2026/bin/x86_64-linux"
PATH="$vbin:/usr/bin:/bin" "$vbin/tlmgr" info --only-installed --data name | LC_ALL=C sort > /tmp/tlmgr-names.txt
cmp -s /out/MANIFEST.txt /tmp/tlmgr-names.txt || { echo "tlmgr package list differs from MANIFEST.txt" >&2; exit 1; }

cat > /tmp/smoke/test.tex <<'TEX'
\documentclass{article}
\usepackage{fontspec}
\usepackage{unibidi-lua}
\usepackage{xfrac}
\begin{document}
Smoke test. \sfrac{1}{2}
\directlua{
  local kv = require("luakeyval")
  local ub = require("unibidi-lua")
  assert(kv ~= nil, "luakeyval unavailable")
  assert(ub ~= nil, "unibidi-lua unavailable")
}
\end{document}
TEX
(cd /tmp/smoke && HOME=/tmp/smoke PATH="$vbin:/usr/bin:/bin" \
  "$vbin/lualatex" --no-shell-escape --halt-on-error --interaction=nonstopmode test.tex >/dev/null)
test -s /tmp/smoke/test.pdf
INNER

cp "$script_dir/packages.txt" "$out_dir/packages.txt"
cp "$script_dir/SOURCES.md" "$out_dir/SOURCES.md"

(
  cd "$out_dir"
  LC_ALL=C sha256sum \
    "$archive_name" \
    LICENSE.CTAN \
    LICENSE.TL \
    LICENSES.tsv \
    MANIFEST.txt \
    SOURCES.md \
    packages.txt > SHA256SUMS
)

if [[ $verify == true ]]; then
  cmp -s "$script_dir/LICENSES.tsv" "$out_dir/LICENSES.tsv" || { echo "LICENSES.tsv drifted" >&2; exit 1; }
  cmp -s "$script_dir/MANIFEST.txt" "$out_dir/MANIFEST.txt" || { echo "MANIFEST.txt drifted" >&2; exit 1; }
  cmp -s "$script_dir/LICENSES/LICENSE.TL" "$out_dir/LICENSE.TL" || { echo "LICENSE.TL drifted" >&2; exit 1; }
  cmp -s "$script_dir/LICENSES/LICENSE.CTAN" "$out_dir/LICENSE.CTAN" || { echo "LICENSE.CTAN drifted" >&2; exit 1; }
  cmp -s "$script_dir/SHA256SUMS" "$out_dir/SHA256SUMS" || {
    echo "SHA256SUMS differs from committed checksums:" >&2
    diff -u "$script_dir/SHA256SUMS" "$out_dir/SHA256SUMS" >&2 || true
    exit 1
  }
  echo "Verified reproducible archive and metadata against committed SHA256SUMS"
fi

cat "$out_dir/SHA256SUMS"
