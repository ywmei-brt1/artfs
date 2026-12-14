#!/usr/bin/env bash
set -euo pipefail

# Simulates a build that selectively fetches only the Git submodules actually
# needed at build time, leaving other declared submodules uninitialized.
#
# Fetched by this script:
#   - third_party/zlib                              (direct, absolute URL)
#   - third_party/lz4                               (direct, relative URL ../../lz4/lz4.git)
#   - third_party/leveldb                           (direct, absolute URL)
#     - third_party/leveldb/third_party/googletest  (nested submodule)
#
# Intentionally NOT fetched (left uninitialized):
#   - third_party/cjson                             (top-level submodule)
#   - third_party/leveldb/third_party/benchmark     (nested submodule inside leveldb)

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "${REPO_ROOT}"

echo "==> Initializing required top-level submodules..."
git submodule update --init --depth 1 third_party/zlib third_party/lz4 third_party/leveldb

echo "==> Initializing required nested submodule (third_party/leveldb/third_party/googletest)..."
git -C third_party/leveldb submodule update --init --depth 1 third_party/googletest

echo "==> Submodule status (entries prefixed with '-' are intentionally uninitialized):"
git submodule status --recursive
