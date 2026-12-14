# artfs

Sample repository for testing Git submodule dependency extraction and SBOM generation with [OSV-SCALIBR](https://github.com/google/osv-scalibr) (`misc/gitrepo` plugin).

It exercises:
- Direct Git submodules with absolute URLs (`madler/zlib`, `google/leveldb`)
- Direct Git submodules with **relative URLs** in `.gitmodules` (`lz4/lz4` via `../../lz4/lz4.git`)
- **Nested Git submodules** (`google/leveldb` → `google/googletest` and `google/benchmark`)
- **Selective / partial submodule checkout** (`DaveGamble/cJSON` at top level and `google/benchmark` nested inside `leveldb` are declared in `.gitmodules` but intentionally left uninitialized by `build.sh`)
- A vendored dependency directory (`libfuse` via `vendor/libfuse/METADATA`)

## Repository Structure (After `git clone` + `./build.sh`)

> Note: `.git/` and each submodule's `.git` pointer file are generated locally by `git clone` and `./build.sh`; they are not committed to Git and do not appear in GitHub's web UI.

Each file below is tagged by whether it is needed for sparse dependency/submodule metadata collection:
- **`[NEEDED]`** — Collect as-is
- **`[NEEDED - SANITIZED]`** — Collect only after sanitizing (keep safe `[remote]` / `[submodule]` URLs; strip `[credential]`, `[http]`, tokens, and embedded userinfo)
- **`[NOT NEEDED]`** — Skip completely (source code, docs, scripts, uninitialized submodule dirs, and heavy `.git` internals)

```text
artfs/
├── .git/                                                           # Generated locally by `git clone`
│   ├── HEAD                                                        # [NEEDED]             Host commit SHA or symbolic ref
│   ├── config                                                      # [NEEDED - SANITIZED] Host remote & submodule URLs (strip credentials/auth)
│   ├── refs/
│   │   ├── heads/main                                              # [NEEDED]             Only the ref targeted by HEAD (if symbolic)
│   │   └── remotes/...                                             # [NOT NEEDED]         Other refs not targeted by HEAD
│   ├── packed-refs                                                 # [NEEDED]             Only if HEAD's symbolic ref is packed (matched line only)
│   ├── index, objects/, hooks/, logs/, info/, description          # [NOT NEEDED]         Heavy/internal Git data
│   └── modules/third_party/                                        # Generated locally by `./build.sh` for fetched submodules
│       ├── zlib/
│       │   ├── HEAD                                                # [NEEDED]             Submodule checked-out commit SHA / ref
│       │   ├── config                                              # [NEEDED - SANITIZED] Resolved remote URL (strip credentials/auth)
│       │   └── index, objects/, hooks/, logs/, info/, shallow      # [NOT NEEDED]         Heavy/internal Git data
│       ├── lz4/
│       │   ├── HEAD                                                # [NEEDED]             Submodule checked-out commit SHA / ref
│       │   ├── config                                              # [NEEDED - SANITIZED] Resolved relative URL -> github.com/lz4/lz4
│       │   └── index, objects/, hooks/, logs/, info/, shallow      # [NOT NEEDED]         Heavy/internal Git data
│       └── leveldb/
│           ├── HEAD                                                # [NEEDED]             Submodule checked-out commit SHA / ref
│           ├── config                                              # [NEEDED - SANITIZED] Resolved remote URL (strip credentials/auth)
│           ├── index, objects/, hooks/, logs/, info/, shallow      # [NOT NEEDED]         Heavy/internal Git data
│           └── modules/third_party/googletest/
│               ├── HEAD                                            # [NEEDED]             Nested submodule checked-out commit SHA / ref
│               ├── config                                          # [NEEDED - SANITIZED] Resolved remote URL (strip credentials/auth)
│               └── index, objects/, hooks/, logs/, info/, shallow  # [NOT NEEDED]         Heavy/internal Git data
├── .gitmodules                                                     # [NEEDED]             Declares 4 top-level submodules (1 uses a relative URL)
├── README.md                                                       # [NOT NEEDED]         Documentation
├── build.sh                                                        # [NOT NEEDED]         Build script (selectively fetches submodules)
├── vendor/
│   └── libfuse/
│       ├── METADATA                                                # [NEEDED]             Vendored dependency metadata
│       └── <source files...>                                       # [NOT NEEDED]         Vendored source files (if any)
└── third_party/
    ├── zlib/                                                       # [FETCHED] Direct submodule (https://github.com/madler/zlib.git)
    │   ├── .git                                                    # [NEEDED]             Pointer file ("gitdir: ../../.git/modules/third_party/zlib")
    │   └── <source files...>                                       # [NOT NEEDED]         Submodule source code
    ├── lz4/                                                        # [FETCHED] Relative-URL submodule (../../lz4/lz4.git -> github.com/lz4/lz4)
    │   ├── .git                                                    # [NEEDED]             Pointer file ("gitdir: ../../.git/modules/third_party/lz4")
    │   └── <source files...>                                       # [NOT NEEDED]         Submodule source code
    ├── leveldb/                                                    # [FETCHED] Direct submodule (https://github.com/google/leveldb.git)
    │   ├── .git                                                    # [NEEDED]             Pointer file ("gitdir: ../../.git/modules/third_party/leveldb")
    │   ├── .gitmodules                                             # [NEEDED]             Nested submodule map (googletest, benchmark)
    │   ├── <source files...>                                       # [NOT NEEDED]         Submodule source code
    │   └── third_party/
    │       ├── googletest/                                         # [FETCHED] Nested submodule (https://github.com/google/googletest.git)
    │       │   ├── .git                                            # [NEEDED]             Pointer file to leveldb's modules/third_party/googletest
    │       │   └── <source files...>                               # [NOT NEEDED]         Nested submodule source code
    │       └── benchmark/                                          # [NOT NEEDED]         [SKIPPED] Uninitialized nested submodule (empty dir)
    └── cjson/                                                      # [NOT NEEDED]         [SKIPPED] Uninitialized top-level submodule (empty dir)
```

### Submodule Matrix

| Path | `.gitmodules` URL | Type | Fetched by `./build.sh`? | Pinned Commit |
| --- | --- | --- | --- | --- |
| `third_party/zlib` | `https://github.com/madler/zlib.git` | Direct (absolute URL) | Yes | `3a4e51569cbdf19726935cd308e69d395d051935` |
| `third_party/lz4` | `../../lz4/lz4.git` | Direct (**relative URL**) | Yes | `7673978ad43fb39d9bf453f94c94ca5a34f80c52` |
| `third_party/leveldb` | `https://github.com/google/leveldb.git` | Direct (has nested submodules) | Yes | `29465588d3dfdc80fba5e198037582b8fdb5dd60` |
| `third_party/leveldb/third_party/googletest` | `https://github.com/google/googletest.git` | **Nested** submodule | Yes | `a35bc7693c117a048152beeb34f6aac354b9423f` |
| `third_party/leveldb/third_party/benchmark` | `https://github.com/google/benchmark` | **Nested** submodule | **No** (uninitialized) | `1a54956777ba672764db09a51960056ea042af7e` |
| `third_party/cjson` | `https://github.com/DaveGamble/cJSON.git` | Direct (absolute URL) | **No** (uninitialized) | `6d9f2443ab071f86e5d9b43025a40929ec41c46c` |

## Usage

Clone the repository **without** `--recurse-submodules`, then run `./build.sh` to simulate a build that only initializes the submodules it actually uses:

```bash
git clone https://github.com/ywmei-brt1/artfs.git
cd artfs
./build.sh
```

`./build.sh` initializes `third_party/zlib`, `third_party/lz4`, `third_party/leveldb`, and `third_party/leveldb/third_party/googletest`, while leaving `third_party/cjson` and `third_party/leveldb/third_party/benchmark` uninitialized (shown with a leading `-` in `git submodule status --recursive`).

Expected `git submodule status --recursive` output after running `./build.sh`:

```text
$ git submodule status --recursive
-6d9f2443ab071f86e5d9b43025a40929ec41c46c third_party/cjson
 29465588d3dfdc80fba5e198037582b8fdb5dd60 third_party/leveldb (heads/main)
-1a54956777ba672764db09a51960056ea042af7e third_party/leveldb/third_party/benchmark
 a35bc7693c117a048152beeb34f6aac354b9423f third_party/leveldb/third_party/googletest (a35bc76)
 7673978ad43fb39d9bf453f94c94ca5a34f80c52 third_party/lz4 (heads/dev)
 3a4e51569cbdf19726935cd308e69d395d051935 third_party/zlib (heads/develop)
```

A leading `-` means the submodule is **uninitialized** (not fetched), while a leading space (` `) means it is **initialized** and checked out at the pinned commit.

## Scanning with OSV-SCALIBR (`misc/gitrepo`)

### Current HEAD Behavior (Before Fixes)

Run SCALIBR with the `misc/gitrepo` plugin:

```bash
scalibr scan \
  --plugins=misc/gitrepo \
  --root=. \
  -o spdx23-json=head.spdx.json
```

With the current upstream `misc/gitrepo` implementation at HEAD, scanning this checkout produces **7 extracted packages (expanded into 14 SPDX packages)** with **3 known issues**:

1. **Missing GitHub `owner/` prefix and duplicate `DESCENDANT_OF` SPDX packages:**
   Every GitHub repository is emitted with only the bare repo name (e.g., `pkg:github/artfs@<sha>`, `pkg:github/zlib@<sha>`, `pkg:github/leveldb@<sha>`), and the SPDX converter then synthesizes a second duplicate package with `owner/repo` linked via `DESCENDANT_OF` (e.g., `zlib DESCENDANT_OF madler/zlib`).

   For example, for `third_party/zlib`:

   - **Actual HEAD SPDX output (2 packages + 1 `DESCENDANT_OF` relationship):**

     ```json
     // Package 1 (missing GitHub owner in name and PURL):
     {
       "name": "zlib",
       "SPDXID": "SPDXRef-Package-zlib-<uuid>",
       "versionInfo": "3a4e51569cbdf19726935cd308e69d395d051935",
       "externalRefs": [{
         "referenceCategory": "PACKAGE-MANAGER",
         "referenceType": "purl",
         "referenceLocator": "pkg:github/zlib@3a4e51569cbdf19726935cd308e69d395d051935"
       }]
     }

     // Package 2 (synthesized duplicate from SourceCode metadata):
     {
       "name": "madler/zlib",
       "SPDXID": "SPDXRef-Package-madler-zlib-3a4e51569cbdf19726935cd308e69d395d051935",
       "versionInfo": "3a4e51569cbdf19726935cd308e69d395d051935",
       "externalRefs": [{
         "referenceCategory": "PACKAGE-MANAGER",
         "referenceType": "purl",
         "referenceLocator": "pkg:github/madler/zlib@3a4e51569cbdf19726935cd308e69d395d051935"
       }]
     }

     // Redundant DESCENDANT_OF relationship:
     {
       "spdxElementId": "SPDXRef-Package-zlib-<uuid>",
       "relatedSpdxElement": "SPDXRef-Package-madler-zlib-3a4e51569cbdf19726935cd308e69d395d051935",
       "relationshipType": "DESCENDANT_OF"
     }
     ```

   - **Expected SPDX output after fix (1 package, no `DESCENDANT_OF`):**

     ```json
     {
       "name": "madler/zlib",
       "SPDXID": "SPDXRef-Package-madler-zlib-<uuid>",
       "versionInfo": "3a4e51569cbdf19726935cd308e69d395d051935",
       "externalRefs": [{
         "referenceCategory": "PACKAGE-MANAGER",
         "referenceType": "purl",
         "referenceLocator": "pkg:github/madler/zlib@3a4e51569cbdf19726935cd308e69d395d051935"
       }]
     }
     ```

2. **Relative `.gitmodules` URLs are not resolved (`third_party/lz4`):**
   Because `third_party/lz4` uses `url = ../../lz4/lz4.git` in `.gitmodules`, `misc/gitrepo` fails to resolve it against `https://github.com/ywmei-brt1/artfs` (and ignores the resolved URL in `.git/config` / `.git/modules/third_party/lz4/config`), emitting broken `pkg:generic` PURLs with literal `../../` instead of `pkg:github/lz4/lz4@...`.

   - **Actual HEAD SPDX output (2 `pkg:generic` packages + 1 `DESCENDANT_OF` relationship):**

     ```json
     // Package 1 (wrong PURL type `generic`, no host/owner):
     {
       "name": "lz4",
       "SPDXID": "SPDXRef-Package-lz4-<uuid>",
       "versionInfo": "7673978ad43fb39d9bf453f94c94ca5a34f80c52",
       "externalRefs": [{
         "referenceCategory": "PACKAGE-MANAGER",
         "referenceType": "purl",
         "referenceLocator": "pkg:generic/lz4@7673978ad43fb39d9bf453f94c94ca5a34f80c52"
       }]
     }

     // Package 2 (synthesized from raw unresolved `../../lz4/lz4` URL):
     {
       "name": "../../lz4/lz4",
       "SPDXID": "SPDXRef-Package-..-..-lz4-lz4-7673978ad43fb39d9bf453f94c94ca5a34f80c52",
       "versionInfo": "7673978ad43fb39d9bf453f94c94ca5a34f80c52",
       "externalRefs": [{
         "referenceCategory": "PACKAGE-MANAGER",
         "referenceType": "purl",
         "referenceLocator": "pkg:generic/../../lz4/lz4@7673978ad43fb39d9bf453f94c94ca5a34f80c52"
       }]
     }

     // Redundant DESCENDANT_OF relationship:
     {
       "spdxElementId": "SPDXRef-Package-lz4-<uuid>",
       "relatedSpdxElement": "SPDXRef-Package-..-..-lz4-lz4-7673978ad43fb39d9bf453f94c94ca5a34f80c52",
       "relationshipType": "DESCENDANT_OF"
     }
     ```

   - **Expected SPDX output after fix (1 resolved GitHub package, no `DESCENDANT_OF`):**

     ```json
     {
       "name": "lz4/lz4",
       "SPDXID": "SPDXRef-Package-lz4-lz4-<uuid>",
       "versionInfo": "7673978ad43fb39d9bf453f94c94ca5a34f80c52",
       "externalRefs": [{
         "referenceCategory": "PACKAGE-MANAGER",
         "referenceType": "purl",
         "referenceLocator": "pkg:github/lz4/lz4@7673978ad43fb39d9bf453f94c94ca5a34f80c52"
       }]
     }
     ```

3. **False positives for uninitialized submodules (`third_party/cjson` and `third_party/leveldb/third_party/benchmark`):**
   Even though `./build.sh` never fetched `third_party/cjson` or `third_party/leveldb/third_party/benchmark`, `misc/gitrepo` falls back to `.git/index` and reports both uninitialized submodules as packages.

| Extracted Package (HEAD) | PURL (HEAD) | Issue |
| --- | --- | --- |
| `artfs` (+ dup `ywmei-brt1/artfs`) | `pkg:github/artfs@<sha>` | Missing `owner/`, duplicate `DESCENDANT_OF` package |
| `zlib` (+ dup `madler/zlib`) | `pkg:github/zlib@3a4e5156...` | Missing `owner/`, duplicate `DESCENDANT_OF` package |
| `lz4` (+ dup `../../lz4/lz4`) | `pkg:generic/lz4@7673978a...` | Relative URL not resolved, wrong `generic` PURL type |
| `leveldb` (+ dup `google/leveldb`) | `pkg:github/leveldb@29465588...` | Missing `owner/`, duplicate `DESCENDANT_OF` package |
| `googletest` (+ dup `google/googletest`) | `pkg:github/googletest@a35bc769...` | Missing `owner/`, duplicate `DESCENDANT_OF` package |
| `cJSON` (+ dup `DaveGamble/cJSON`) | `pkg:github/cJSON@6d9f2443...` | **False positive** (never fetched) |
| `benchmark` (+ dup `google/benchmark`) | `pkg:github/benchmark@1a549567...` | **False positive** (never fetched) |

### Expected Behavior (After `misc/gitrepo` Fixes)

Once the `misc/gitrepo` fixes land (preserving GitHub `owner/repo` without self-`DESCENDANT_OF`, resolving relative `.gitmodules` URLs, and enabling `skip_uninitialized_submodules` for build-time SBOMs):

```bash
scalibr scan \
  --plugins=misc/gitrepo \
  --plugin-config='git_repo:{skip_uninitialized_submodules:true}' \
  --root=. \
  -o spdx23-json=fixed.spdx.json
```

The scan should emit **exactly 5 clean, deduplicated SPDX packages** (no duplicate `DESCENDANT_OF` entries and no uninitialized submodules):

| Package Name | PURL | Location |
| --- | --- | --- |
| `ywmei-brt1/artfs` | `pkg:github/ywmei-brt1/artfs@<head_sha>` | `.git` |
| `madler/zlib` | `pkg:github/madler/zlib@3a4e51569cbdf19726935cd308e69d395d051935` | `third_party/zlib` |
| `lz4/lz4` | `pkg:github/lz4/lz4@7673978ad43fb39d9bf453f94c94ca5a34f80c52` | `third_party/lz4` |
| `google/leveldb` | `pkg:github/google/leveldb@29465588d3dfdc80fba5e198037582b8fdb5dd60` | `third_party/leveldb` |
| `google/googletest` | `pkg:github/google/googletest@a35bc7693c117a048152beeb34f6aac354b9423f` | `third_party/leveldb/third_party/googletest` |

Both uninitialized submodules (`third_party/cjson` and `third_party/leveldb/third_party/benchmark`) are **excluded** when `skip_uninitialized_submodules: true` is set.
