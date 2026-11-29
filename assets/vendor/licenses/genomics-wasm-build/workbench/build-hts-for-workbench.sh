#!/usr/bin/env bash
# How the HTSlib programs of this site were built (29 November 2026): bcftools, SAMtools, bgzip, tabix and htsfile
# 1.21, in a checkout of https://github.com/comparativechrono/genomics-wasm at commit
# e6e8e11c2a27b6b40393d38a6a07af6b0ef4f257, placed at /genomics-wasm. The port itself (tools/hts,
# scripts/build-hts.py) came into that project on 21 October 2026 (pull request 8, merged at 170e9f0).
#
#   EMSDK=/path/to/emsdk-3.1.64 bash build-hts-for-workbench.sh
#
# The repository's own build script does the work: for HTSlib, SAMtools and bcftools 1.21 it builds the WebAssembly
# programs with the port's changes (bcftools with its 39 plugins built in). The site uses bcftools, samtools, bgzip,
# tabix and htsfile (their .mjs and .wasm files). What was added here, as for Delly and minigraph
# (build-delly-minigraph-for-workbench.sh):
#  - The build machine's folders are mapped out of the strings that the compiler writes into programs:
#    -ffile-prefix-map in EMCC_CFLAGS, which reaches every emcc call.
#  - samtools --version prints the folders it was configured with (CPPFLAGS, LDFLAGS, HTSDIR – SAMtools' and
#    HTSlib's), and build-hts.py builds in build/hts/ID, where ID is new at every build (uuid4). So the checkout is at
#    /genomics-wasm, and ID is 00000000000000000000000000000000: what samtools prints names no other computer, and two
#    builds make the same files. (The other programs print no folders; they were the same in every build.)
#  - The release archives of bcftools, SAMtools and HTSlib 1.21, zlib 1.3.1, bzip2 1.0.8 and xz 5.4.6 were downloaded
#    into build/downloads/ first, from the addresses in tools/hts/versions.lock.json; the build checks their SHA-256
#    and size against that file before it unpacks them.
#  - The build ran without network access (unshare -rn).
#  - Emscripten's cache of its own C runtime is kept inside the toolchain (EM_CACHE), whose folder must be writable.
set -euo pipefail
GW=/genomics-wasm
: "${EMSDK:?the folder of Emscripten 3.1.64 (scripts/setup-emsdk.sh)}"
cd "$GW"
test "$(git rev-parse HEAD)" = e6e8e11c2a27b6b40393d38a6a07af6b0ef4f257 || { echo "$GW is not at commit e6e8e11" >&2; exit 1; }
for f in bcftools-1.21.tar.bz2 samtools-1.21.tar.bz2 htslib-1.21.tar.bz2 zlib-1.3.1.tar.gz bzip2-1.0.8.tar.gz xz-5.4.6.tar.bz2; do
  test -f "build/downloads/$f" || { echo "build/downloads/$f is missing: download it first (versions.lock.json)" >&2; exit 1; }
done
ID=00000000000000000000000000000000
rm -rf "build/hts/$ID"

set +u; source "$EMSDK/emsdk_env.sh"; set -u
export EM_CACHE="$EMSDK/upstream/emscripten/cache"
export EMCC_CFLAGS="-ffile-prefix-map=$GW/= -ffile-prefix-map=$EMSDK/=emsdk/"
export EM_NODE_JS="$(command -v node)"
export JOBS=2
python3 - <<'PY'
import runpy, sys, uuid
uuid.uuid4 = lambda: uuid.UUID(int=0)
sys.argv = ['scripts/build-hts.py', 'wasm', '--version', '1.21']
runpy.run_path('scripts/build-hts.py', run_name='__main__')
PY
