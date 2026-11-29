#!/usr/bin/env bash
# How bcftools 1.21, with its plugins, was built for this site (29 November 2026), in a checkout of
# https://github.com/comparativechrono/genomics-wasm at commit e6e8e11c2a27b6b40393d38a6a07af6b0ef4f257. The port itself
# (tools/hts, scripts/build-hts.py) came into that project on 21 October 2026 (pull request 8, merged at 170e9f0).
#
#   GENOMICS_WASM=/path/to/genomics-wasm EMSDK=/path/to/emsdk-3.1.64 bash build-bcftools-for-workbench.sh
#
# The repository's own build script does the work: for HTSlib, SAMtools and bcftools 1.21 it builds the unchanged native
# programs (with bcftools' plugins as shared libraries, as upstream makes them), the native programs with the port's
# changes (the plugins built into bcftools), and the WebAssembly programs ("all"). Of what it makes, the site uses
# bcftools.mjs and bcftools.wasm alone. What was added here, as for Delly and minigraph
# (build-delly-minigraph-for-workbench.sh):
#  - The build machine's folders are mapped out of the strings that the compiler writes into programs:
#    -ffile-prefix-map in EMCC_CFLAGS, which reaches every emcc call (only the WebAssembly build uses emcc).
#  - The release archives of bcftools, SAMtools and HTSlib 1.21, zlib 1.3.1, bzip2 1.0.8 and xz 5.4.6 were downloaded
#    into build/downloads/ first, from the addresses in tools/hts/versions.lock.json; the build checks their SHA-256
#    and size against that file before it unpacks them.
#  - The build then ran without network access (unshare -rn).
#  - Emscripten's cache of its own C runtime is kept inside the toolchain (EM_CACHE), whose folder must be writable.
set -euo pipefail
GW=${GENOMICS_WASM:?set GENOMICS_WASM to the genomics-wasm checkout}
: "${EMSDK:?the folder of Emscripten 3.1.64 (scripts/setup-emsdk.sh)}"
cd "$GW"
for f in bcftools-1.21.tar.bz2 samtools-1.21.tar.bz2 htslib-1.21.tar.bz2 zlib-1.3.1.tar.gz bzip2-1.0.8.tar.gz xz-5.4.6.tar.bz2; do
  test -f "build/downloads/$f" || { echo "build/downloads/$f is missing: download it first (versions.lock.json)" >&2; exit 1; }
done

set +u; source "$EMSDK/emsdk_env.sh"; set -u
export EM_CACHE="$EMSDK/upstream/emscripten/cache"
export EMCC_CFLAGS="-ffile-prefix-map=$GW/= -ffile-prefix-map=$EMSDK/=emsdk/"
export EM_NODE_JS="$(command -v node)"
export JOBS=2
python3 scripts/build-hts.py all --version 1.21
