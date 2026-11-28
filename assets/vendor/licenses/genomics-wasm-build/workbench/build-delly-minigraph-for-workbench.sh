#!/usr/bin/env bash
# How Delly and minigraph were built for this site (28 November 2026), in a checkout of
# https://github.com/comparativechrono/genomics-wasm at commit e6e8e11c2a27b6b40393d38a6a07af6b0ef4f257 (the merge of its
# Delly 2.8.2 port; its minigraph 0.21 port was merged just before, at 5f4bc66).
#
#   GENOMICS_WASM=/path/to/genomics-wasm EMSDK=/path/to/emsdk-3.1.64 bash build-delly-minigraph-for-workbench.sh
#
# The repository's own build scripts do the work; each builds the unchanged native program, the native program with the
# port's changes, and the WebAssembly program ("all"). What was added here, as for PLINK 2
# (build-plink2-for-workbench.sh):
#  - The build machine's folders are mapped out of the strings that the compiler writes into programs:
#    -ffile-prefix-map in EMCC_CFLAGS, which reaches every emcc call (only the WebAssembly builds use emcc).
#  - The archives that GitHub makes (codeload.github.com) could not be downloaded from the build machine. They were made
#    again from the git repositories with recreate-github-archive.sh, which checks the SHA-256 of the lock files
#    (tools/delly/sources.lock.json, tools/minigraph/sources.lock.json): Delly at commit 4aac394 (tag v2.8.2) and
#    minigraph at commit 7e3e65c (tag v0.21) – byte for byte. HTSlib 1.21, zlib 1.3.1, bzip2 1.0.8, xz 5.4.6 and Boost
#    1.87.0 are the release archives the lock files name, with their SHA-256.
#  - The builds ran without network access (unshare -rn), once the archives were in build/downloads/.
#  - Emscripten keeps the libraries it compiles for itself (its C and C++ runtime) in a cache. EM_CACHE puts that cache
#    inside the toolchain, where Emscripten puts it when it can write there: the C++ runtime's messages then name its
#    source files from the toolchain (../../../system/lib/…). A first build ran where the toolchain's folder (unpacked
#    as another user's) could not be written to; Emscripten then kept its cache in the home folder, and one message of
#    the C++ runtime in delly.wasm named the build machine's folders. The toolchain's folder must be writable.
set -euo pipefail
GW=${GENOMICS_WASM:?set GENOMICS_WASM to the genomics-wasm checkout}
: "${EMSDK:?the folder of Emscripten 3.1.64 (scripts/setup-emsdk.sh)}"
HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
cd "$GW"
D=build/downloads
mkdir -p "$D"
A="$HERE/recreate-github-archive.sh"
"$A" https://github.com/dellytools/delly.git 4aac39489f2784262630fb7f18560706b4b14155 delly-4aac39489f2784262630fb7f18560706b4b14155 $D/delly-4aac39489f2784262630fb7f18560706b4b14155.tar.gz 96bcbc7701dbc038d8c06a09baa08bab5e27331baebb6c5369c0b792ec17fa3e
"$A" https://github.com/lh3/minigraph.git 7e3e65c5e55a10e2968f32cef5c04eee9330521b minigraph-7e3e65c5e55a10e2968f32cef5c04eee9330521b $D/minigraph-0.21.tar.gz c6f52a5692aeb83969045e4611f50d58a462830991106f727c1d70fbeb6b5d68

set +u; source "$EMSDK/emsdk_env.sh"; set -u
export EM_CACHE="$EMSDK/upstream/emscripten/cache"
export EMCC_CFLAGS="-ffile-prefix-map=$GW/= -ffile-prefix-map=$EMSDK/=emsdk/"
export EM_NODE_JS="$(command -v node)"
export JOBS=2
bash scripts/build-minigraph.sh all
bash scripts/build-delly.sh all
