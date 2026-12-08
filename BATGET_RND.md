# batget — research and design

Status: draft 0.6; batget 0.2.0 implements sections 6 and 10 except what is marked "later". Open to change until the first tagged release of `banix`.

batget is the package manager of banix, a Unix-like userland for Windows written in batch.
It lives in this repository and is always shipped as one file, `batget.bat`.

Words used below:

| term | meaning |
|---|---|
| banix root | the folder that holds `.babin`, `.balib`, `.ini`, `.var` and vendor folders |
| package | one id and one version line; its repositories in different languages are its implementations (4.5) |
| implementation | one repository of a package, `<id>-<kind>-in-<language>-for-pm_batget` |
| id | the name a package is installed by, such as `net-tools` |
| bin | a command a user runs, such as `ifconfig` |
| lib | a file of blocks that other code calls, such as `argp` |
| block | a label and the lines under it up to the next label in column 0 |
| shim | a one-line `.bat` that forwards to the real `.cmd` |
| singlefile | one `.bat` with every library block it needs built in |
| record | the field table of a package, read from a `README.md` |

---

## 1. Repositories

| repository | holds |
|---|---|
| `banix-system-in-batchfile-for-sysadmin` | `batget` (singlefile), this document, the banix root layout |
| `batget-batchfile-repos` | the index: `README.md`, `README_RU.md` (catalog, built by CI), `<id>/README.md`, `<id>/README_RU.md` (overrides), `LICENSE.md`, and in `.github/` the shared package workflow and the catalog workflow |
| `<name>-<kind>-in-<language>-for-pm_batget` | one package each, under the owners batget is configured for; `<language>` is `batchfile` for code batget places as is, another language for a package shipped as a built `.bat` (section 10.2.1) |

Every repository has `LICENSE.md` (MIT).

## 2. Layout of a banix root

```
banix/
├─ .babin/
│  ├─ <bin>.bat              shim, written by batget
│  └─ <id>/<bin>.cmd         real code of a bin
├─ .balib/
│  ├─ <lib>.bat              shim, written by batget
│  └─ <id>/<lib>.cmd         real code of a lib
├─ <vendor>/                 vendor scripts, such as asus/kbcolors.ps1; no .bat files
├─ .ini/                     configuration, like /etc
│  ├─ batget.ini
│  └─ batget.d/<source>.ini
└─ .var/                     state, like /var/lib
   └─ batget/
      ├─ lists/              cached records and repository list
      ├─ status.db
      └─ info/<id>.files
```

- `.babin` is the only folder that goes on `PATH`.
- Only batget writes shims, `.var/batget/`, `.babin/<id>/`, `.balib/<id>/` and vendor folders. Users edit `.ini/` only.
- State that tools keep at run time belongs in `.var/<tool>/`. (`.ini/banix.db` predates this rule.)

## 3. Shims

```bat
@"%~dp0net-tools\ifconfig.cmd" %*
```

- A shim never uses `call`: `call` expands `%` a second time and doubles `^` in the arguments.
  Without it, control passes to the `.cmd` and `ERRORLEVEL` reaches the caller unchanged.
- A shim has exactly one line. batget refuses to overwrite a file that differs from the shim it would write,
  unless `--force` is given.

## 4. Packages

### 4.1 Kinds

| kind | repository folder | installs to | provides |
|---|---|---|---|
| `cli` | `bin/`, `src/` | `.babin/<id>/` | bins (and shims in `.babin/`), and the sources they run |
| `lib` | `lib/` | `.balib/<id>/` | libs (and shims in `.balib/`) |
| `sys` | `<vendor>/` | `<vendor>/` | vendor scripts, run by a bin |
| `system` | — | banix root | `batget.bat` and the root layout; only `banix` |
| `meta` | — | nothing | only `depends`; exists only in the index |

### 4.2 Ids and repositories

- Id: lowercase `a-z`, `0-9`, `-`; starts with a letter; at most 32 characters.
- Bins and libs share one name space with ids.
- By default a repository `<id>-<kind>-in-<language>-for-pm_batget` gives the package `<id>`.
  The kind in the repository name is informative; the record decides.
- Repositories that differ only in `<language>` are implementations of one package (4.5). When a name is
  taken by another kind already, the later one keeps the kind in its id (`foo-cli` and `foo-lib` give `foo`
  and `foo-lib`): a cli and a lib of one name are different packages.
- The index may give a package another id, another repository, or add a repository with any name (section 6).

### 4.3 Versions and releases

- A release is a GitHub release with the tag `v<major>.<minor>.<patch>`.
- `version` in the record must equal the tag without `v`; CI refuses a tag that does not match.
- A release is the proof that CI passed: a tag without a release is not a version, and an implementation
  with no release is neither installed nor listed. batget takes the files of a release from the sources at its
  tag, never the files attached to it (those are for people without banix).
- batget compares versions only between implementations of one package (4.5).

### 4.4 Repository of a package

```
<repo>/
├─ README.md           record + description (English, canonical)
├─ README_RU.md        the same in Russian, for people
├─ LICENSE.md
├─ .gitattributes      *.cmd -text, *.bat -text, *.ps1 -text
├─ bin/<bin>.cmd       kind cli: the command, or a wrapper that runs the sources
├─ src/<file>          kind cli: sources the bins run (field src), such as <id>.js, <id>.wsf, <id>.vbs
├─ lib/<lib>.cmd       kind lib
├─ <vendor>/...        kind sys
└─ test/               optional
```

Code files are stored with CRLF in git (`-text`), because batget downloads them through raw URLs exactly as
stored, and batch files with LF line ends miss labels.

### 4.5 Implementations

One package may be written in several languages: `textutils-cli-in-jscript-for-pm_batget` and a later
`textutils-cli-in-vbscript-for-pm_batget` are two implementations of `textutils`. Within one version they are
one for one: the same bins, options and output, checked by the same tests.

- `update` reads the latest release of every implementation and keeps the record at that tag.
- The default choice is the newest version; of equal versions batchfile, then vbscript, jscript, powershell.
- An implementation whose engine this Windows lacks is skipped: vbscript needs `vbscript.dll` and `cscript.exe`,
  jscript `jscript.dll` and `cscript.exe`, powershell `powershell.exe`. Microsoft is removing VBScript from
  Windows (a Feature on Demand from 24H2, off by default later), so a jscript or batchfile implementation of
  the same package takes over there. `engines=` in `batget.ini` overrides the check (10.3).
- `--impl <language>` picks an implementation for the ids named on the command line.
- An installed package keeps its language (`pkg.<id>.lang`); installing it again takes the same language
  unless `--impl` says otherwise.
- An index override with `repo` pins a package to that one repository.

## 5. Records in README.md

The English `README.md` is the only source batget reads. `README_RU.md` is for people; CI checks that
its field table is identical to the English one.

### 5.1 Form

```md
# net-tools

Classic network configuration tools for banix: ifconfig.

| field | value |
|---|---|
| kind | cli |
| version | 0.1.0 |
| category | net |
| bin | `ifconfig` |
| depends | [argp][] [bdb][] [ifname][] |
| license | MIT |

...any text for people...

[argp]: https://github.com/slnknrr-dev/argp-lib-in-batchfile-for-pm_batget
[bdb]: https://github.com/slnknrr-dev/bdb-lib-in-batchfile-for-pm_batget
[ifname]: https://github.com/slnknrr-dev/ifname-lib-in-batchfile-for-pm_batget
```

- The level-one heading is the id.
- The first paragraph after it is the summary, one line.
- The first table whose header row is `| field | value |` holds the fields. Other tables are ignored.
- batget splits each row on `|`, trims spaces and removes backticks.
- A list is separated by spaces; an item is `` `name` `` or `[name][]`.
- Links use the reference form `[name][]`, defined at the bottom. The inline form `[name](url)` is not allowed
  in the table: `(` and `)` break `for ... in (...)`.
- A value must not contain `| ( ) % ! ^ & < > "`. CI rejects the file otherwise.
- Unknown fields are ignored, so new fields do not break older batget.

### 5.2 Fields

| field | meaning |
|---|---|
| `kind` | `cli`, `lib`, `sys`, `system` or `meta` |
| `version` | `<major>.<minor>.<patch>` of the next or current release |
| `category` | one word for the catalog: `net`, `users`, `system`, `vendor`, `dev`, `compat`, `lib` |
| `bin` | bins; each is `bin/<bin>.cmd` |
| `src` | kind `cli`: files of `src/` the bins run; each goes next to them into `.babin/<id>/` |
| `lib` | libs; each is `lib/<lib>.cmd`, or `lib/<file>` when it has an extension (such as `jslib.js`), with no shim |
| `vendor` | kind `sys`: the folder, such as `asus` |
| `files` | kind `sys`: every installable path, such as `asus/kbcolors.ps1` |
| `shim` | `no`: write no shims (commands that keep Windows names) |
| `depends` | ids installed first |
| `replaces` | ids whose files this one may take over |
| `license` | SPDX id |
| `repo` | override only: `owner/repository` |
| `ref` | override only: a tag to install instead of the latest release |

## 6. The index (batget-batchfile-repos)

```
batget-batchfile-repos/
├─ README.md / README_RU.md          catalog: one table per category
├─ <id>/README.md / README_RU.md     override of one package
├─ LICENSE.md
└─ .github/workflows/package.yml, packages.yml; .github/scripts/package.sh, catalog.sh
```

### 6.1 Catalog

```md
## net

| id | summary | implementations |
|---|---|---|
| [net-tools][] | Classic network configuration tools for banix: ifconfig. | batchfile 0.1.1 |
```

The summary comes from the implementation batget would choose (4.5); the last column lists every released one.
batget reads only the first column (the ids) of every catalog table. The catalog lists every package the
index knows, also those found by the naming rule.

### 6.2 Overrides

An override is a record in `<id>/README.md`. It is merged with the record of the repository field by field:

- a field present in the override wins;
- a field missing in the override comes from the repository's `README.md`;
- `repo` in the override points batget to another repository (any name);
- the folder name is the id, so an override can rename a package.

A `meta` package and a package without a `README.md` record of its own are complete records in the index.

### 6.3 Finding packages

1. One API request lists the repositories of each configured owner:
   `GET /users/<owner>/repos?per_page=100`. Names ending in `-for-pm_batget` become implementations; the id is the name without `-in-<language>-for-pm_batget` and the kind (4.2).
2. The catalog `README.md` of each index source is read through `raw.githubusercontent.com` (no API limit).
3. Overrides win over what step 1 found. Ids only in the catalog come from their override's `repo`.
4. The latest release of every implementation is read without the API, in one parallel `curl -K` call:
   `https://github.com/<o>/<r>/releases/latest` redirects to `.../releases/tag/<tag>`.
5. Records are read through raw URLs at those tags and cached in `.var/batget/lists/repo/<o>/<r>/`.
6. For every id batget keeps the implementation it would choose (4.5) in `packages.txt`, and all of them in `impls.txt`.

The latest release is read without the API. Without network batget works from the cache.

## 7. Code: calling convention

### 7.1 Variables

- No `setlocal` in any bin or lib. Results travel in the environment.
- A lib keeps its state in `.<lib>.<name>`; a bin in `.<short>.<name>`.
- `argc`, `argv[n]`, `argk[n]` are the only variables without a dot prefix. They belong to `argp`.
- A handler reads option values from `.argp.e` (escaped for one unquoted `set`), never from `.argp.v`.

### 7.2 Calling a lib

```bat
@call "%~dp0..\..\.balib\bdb\bdb.cmd" :.bdb.load "%.kb.dbf%" "%.kb.key%" ".kb.db."
```

- The path goes straight to the `.cmd` of the owning package, not through the shim. `bac` relies on that path.
- The first argument is the label to run. User data never travels as an argument; use the environment.
- Every lib file starts with a dispatcher, before its first label:

```bat
@rem bdb: library; public: .bdb.load .bdb.save .bdb.list .bdb.get .bdb.put
@for %%L in (:.bdb.load :.bdb.save :.bdb.list :.bdb.get :.bdb.put) do @if "%~1" == "%%L" (@shift /1&@goto %%L)
@goto bdb
```

- The dispatcher shifts the label away; a lib that is also a command falls through to its command block.
- Only listed blocks are public. A public block ends with `@goto :eof` and never jumps out of its file.
- Lines before the first label are not a block, so `bac` never copies a dispatcher.
- Code files are `.cmd`. In a `.cmd` file every successful `set` resets `ERRORLEVEL` to `0`, so an exit code
  is kept in the variable `ERRORLEVEL` and turned into the real one only by `:.std.err.out`, at the very end.
- Files use CRLF line ends. With LF only, `goto` and `call :label` miss labels.

### 7.3 Local blocks

Some blocks run in the frame of the bin itself and are copied into every bin:

| block | why it must be local |
|---|---|
| `:.std.err.out` | sets the final exit code of the bin |
| `:.argp.parse` | reads `%1`, `%2`, … of the bin (through `call` they would already be changed) and calls the `:arg[...]` handlers, which are labels of the bin |
| `:.argp.next`, `:.argp.stop`, `:.argp.take`, `:.argp.peek`, `:.argp.need`, `:.argp.fail` | where a handler goes; they return to the parse loop |

`argp.cmd` carries them after its public blocks (`@rem local: ...`). In a singlefile the lib's copy replaces the
bin's, so the text must be the same. `bac sync` will refresh them in a source file; CI will fail on an old copy.

### 7.4 Arguments (argp, second version)

1. A bin starts with `@goto .argp.parse`.
2. `:.argp.parse` calls `argp.cmd :.argp.begin` (reset, temporary file, read the `:arg[...]` declarations),
   then captures each raw argument in the frame of the bin (`rem # %1 #` with echo on) and hands it to
   `:.argp.cap.post`, which stores `.argp.rw[n]` (word, quotes as `{q}`) and `.argp.rk[n]` (kind `p`, `q`, `e`, `j`).
3. The loop calls `:.argp.step`. It matches words, stores positional words in `argv[]`/`argk[]`, handles
   bundles (`-ab`), `--` and Windows options (`/O:value`), and returns `.argp.hit`, `.argp.done` or `.argp.err`.
4. On a hit the bin runs `call :<handler>`. The handler leaves through `.argp.next`, `.argp.take`/`.argp.peek`
   (with `.argp.ret`), `.argp.stop`, `.argp.need` or `.argp.fail`. The last three set `.argp.halt`; the loop then
   ends the bin through `:.std.err.out`.
5. On `.argp.done` the loop cleans up and does `goto main`.

A handler must not end the bin itself (`goto .std.err.out`): it runs inside `call`.
Handlers of first-version bins work unchanged; only the built-in argp blocks are replaced.

## 8. Vendor packages

A vendor package (`<vendor>-sys-in-batchfile-for-pm_batget`, kind `sys`) installs scripts into `<vendor>/`.
It depends on `vendor`, whose bins find the vendor and run the script:

- `vendor` prints the hardware vendor as one lowercase word (`asus`, `dell`, `lenovo`, …).
- `kbcolors` (also in `vendor`) keeps the color, the color models and `banix.db`, and runs
  `<vendor>\kbcolors.ps1 -R r -G g -B b -Brightness n [-Temporary] [-DryRun]`.

The script prints one line: `OK`, `ERR <text>`, or with `-DryRun` `+ <call>`.
Vendor folders hold PowerShell scripts only, at their top level; no `.bat` files.

## 9. Dependencies

- `depends` lists ids, nothing else. No version ranges.
- CI scans every `.cmd` for `\.balib\<id>\` and fails when an id is used but missing from `depends`,
  listed but unused (except `meta`), or names a file the package does not provide.
- `batget install a b c`: depth-first walk over `depends`; `.bg.path.<id>` marks the current path (meeting it
  again is a cycle, printed as the path); `.bg.seen.<id>` marks finished ids. An id leaves the walk after its
  dependencies; that is the install order. Before anything is written, every file is checked against
  `status.db`: a file owned by another package stops the run unless `replaces` names that owner.
- `remove` refuses while another installed package depends on the id, unless `--cascade` is given.
  `autoremove` removes packages installed only as dependencies and no longer needed.
- `LOCK.md` pins an exact set: a table `| id | ref | sha256 |`, where `sha256` is the hash of that release's
  `SHA256SUMS`. CI publishes one with every release; `batget install --locked LOCK.md` installs exactly it or nothing.

## 10. batget

### 10.1 Commands

```
batget [-y] [-L lang] [--impl LANG] COMMAND [ID...]
```

| command | does | since |
|---|---|---|
| `update` | read the repository list, the catalog, the overrides and every record again | 0.1.0 |
| `search [word...]` | packages whose id, `README.md`, `README_<LANG>.md` or override has every word (any case for Latin letters); no word lists everything | 0.1.0 |
| `show <id>...` | merged record, where the package comes from (repository, language, release), its implementations and which of them this Windows cannot run, installed or not, then the README in the chosen language: its text for people, without tables, code fences, link definitions, badges, images, html and mermaid blocks | 0.1.0, implementations 0.2.0, filter 0.2.2 |
| `install <id>...` | resolve dependencies, print each package with its version and source, ask `[y/N]`, download, check, place files, write shims, record; asks again before replacing files it did not install | 0.1.0 |
| `remove <id>...` | refuse while an installed package depends on it, ask `[y/N]`, delete the recorded files and empty folders | 0.1.0 |
| `list [-i]` | every package, or the installed ones | 0.1.0 |
| `install --locked`, `install --deps-only`, `link`, `autoremove`, `upgrade`, `files`, `owner` | as described above | later |

Options: `-y` answers yes to every question (also to replacing foreign files); `-L xx` picks the language;
`--impl <language>` picks the implementation of the named ids (`batchfile`, `vbscript`, `jscript`, `powershell`).
Exit codes: `0` done, `1` nothing to do, not found or answered no, `2` usage error, `3` network or hash error,
`4` conflict or dependency error.

Lists are read on the first command that needs them, so a fresh `batget.bat` can `search` at once.

### 10.1.1 Language

A description in language `xx` comes from `README_XX.md` (package or override), else from `README.md`.
The code `xx` is, in this order: `-L xx`; the variable `BATGET_LANG`; the Windows display language from
PowerShell (`CurrentUICulture.TwoLetterISOLanguageName`), when PowerShell is present; the console code page
from `chcp` (`866`, `1251` → `ru`, `852` → `pl`, `932` → `ja`, …), when `chcp.com` is present; else `en`.

READMEs are UTF-8. batget switches the console to code page 65001 at start and back at every exit, including
argument errors (through the argp hook `.argp.onexit`), so localized text prints as is and search words arrive
as UTF-8. findstr reads command-line strings in the ANSI code page, so search words go to findstr through a
file (`/g:`), which compares bytes.

### 10.1.2 Packages without a release

Since 0.2.0 an implementation without a release is skipped by `update` (with a note), so it is not installed and
not listed. Up to 0.1.5 batget installed such a package from `HEAD` of its default branch.

### 10.2 Download and check

For a release `<tag>` of `<o>/<r>`, each file comes from `https://raw.githubusercontent.com/<o>/<r>/<tag>/<file>`:
the sources at the tag, in every language. The tag fixes the content; the release only proves that CI passed
(4.3). Up to 0.1.5 batget also checked every file against the `SHA256SUMS` of the release; that file lists
built files too and stays for people who download them.

No archive, so nothing to unpack. All downloads of one step go to one `curl.exe -K` call (one process,
one connection); without `curl.exe` (before Windows 10 1803) one PowerShell process downloads the same list.
The latest release tag comes from the redirect of `releases/latest` (`curl -w %{redirect_url}`), not from the API.

Where files go:

| kind | from | to | shim |
|---|---|---|---|
| `cli` | `bin/<bin>.cmd` | `.babin/<id>/<bin>.cmd` | `.babin/<bin>.bat`, unless `shim` is `no` |
| `cli` | `src/<file>` (field `src`) | `.babin/<id>/<file>` | — |
| `lib` | `lib/<lib>.cmd` | `.balib/<id>/<lib>.cmd` | `.balib/<lib>.bat` |
| `lib` | `lib/<file>` with an extension | `.balib/<id>/<file>` | — |
| `sys` | each path in `files` | the same path under the root | — |
| `system` | `<bin>.bat` | `.babin/<bin>.bat` | — |

#### 10.2.0 Meta packages

A meta package lives only in the index: `<id>/README.md` with `kind` `meta`, `depends` and no `repo`. batget (since 0.1.5)
lists it, installs what it depends on and records it; it has no files of its own. The index has `base` (the everyday
commands) and `net` (the network commands).

Since 0.2.0 records and files come from the same tag, so a push that adds a command is seen after its release only.

#### 10.2.1 Packages in other languages

A package written in another language is installed from its sources too, the way Unix shares files: the bins
are `bin/<bin>.cmd` wrappers, the sources are listed in `src`, and a shared library is a package of its own.
`textutils-cli-in-jscript-for-pm_batget`:

```md
| bin | `cat` `cut` `grep` … |
| src | `textutils.js` `textutils.wsf` |
| depends | `jslib` |
```

gives `.babin/textutils/cat.cmd` (runs `cscript //job:cat textutils.wsf`), `.babin/textutils/textutils.js`,
`.babin/textutils/textutils.wsf` (which loads `..\..\.balib\jslib\jslib.js`) and, from `jslib` (`lib` `jslib.js`),
`.balib/jslib/jslib.js`. `ash-cli-in-vbscript-for-pm_batget` is `bin/ash.cmd` and `src/ash.vbs`. Their CI tests
the files laid out this way and, for people without banix, packs every command with batpak into one `<bin>.bat`
attached to the release. Up to 0.1.5 batget installed those packs (field `asset`, gone in 0.2.0).

`shim: no` is for packages whose commands keep Windows names (`win`, `winold`, `winserv`): a shim would hide
`where.exe` or another package's `whoami`. Their folder goes on `PATH` by choice.

### 10.3 Configuration

`.ini/batget.ini`, `key=value`, `#` starts a comment:

```ini
owners=slnknrr-dev
index=https://raw.githubusercontent.com/slnknrr-dev/batget-batchfile-repos/HEAD
# engines=batchfile jscript
```

`owners` is a space-separated list. `engines`, when set, is the list of languages this root may run (batchfile
always runs); without it batget looks for the engines itself (4.5). Change it, then run `batget update`. Planned: `proxy`, `token.env` (a variable holding a GitHub token for the
API, never written anywhere), and `.ini/batget.d/<source>.ini` for more indexes with a `priority`.

### 10.4 State

| file | holds |
|---|---|
| `.var/batget/lists/repos.<owner>.json` | the API answer |
| `.var/batget/lists/index/` | the catalog and the overrides |
| `.var/batget/lists/tags.txt` | `<owner>/<repository> <tag>` of the latest release of each implementation |
| `.var/batget/lists/repo/<owner>/<repository>/` | `README.md` and `README_<LANG>.md` of each implementation, at its tag |
| `.var/batget/lists/impls.txt` | `<id> <owner>/<repository> <tag> <language> <version>` of every released implementation, after overrides; `<id> - - - -` for a meta package |
| `.var/batget/lists/packages.txt` | the same line of the implementation batget would choose for each id (4.5) |
| `.var/batget/lists/pkg/<id>/` | a copy of the README files of the chosen implementation, for readers of the lists such as `man` (since 0.2.1) |
| `.var/batget/status.db` | `pkg.<id>.ref`, `pkg.<id>.repo`, `pkg.<id>.version`, `pkg.<id>.lang`, `pkg.<id>.auto`, `own.<path>=<id>` |
| `.var/batget/info/<id>.files` | every path the package wrote |

`status.db` is plain lines read with `findstr`; batget needs no library at run time.

`remove` deletes exactly the files in `info/<id>.files`, then empty package folders.
Files a user created there are left in place and reported.

### 10.5 Always one file

The source is `bin/batget.cmd` in this repository (it calls `argp`); `bac` builds `batget.bat` from it, which is
committed next to it and attached to every release. batget never depends on installed libs.

Where the root is: `%BANIX_ROOT%` if set; else the parent of `.babin` when `batget.bat` lives there; else the
folder of `batget.bat` itself, which is how a fresh copy installs banix around itself.

cmd reads a running `.bat` from disk as it goes, so batget never overwrites itself in the middle of a run.
`batget install banix` puts the new file next to itself and replaces itself in the last line it runs:

```bat
@if defined .bg.self @call :bg.clean&@copy /y "%.bg.self%" "%~f0" >NUL&@del "%.bg.self%" >NUL 2>NUL&@exit /b 0
```

## 11. Build and release

### 11.1 bac

`bac [-o out.bat] source.cmd` (package `bac`, formerly `bapp`):

1. Rewrite the source into the output: every `"%~dp0..\..\.balib\<id>\<lib>.cmd" :<label>` becomes `:<label>`,
   and `<id>\<lib>` joins the queue unless seen before.
2. Take the next library from the queue, rewrite it the same way (its own calls join the queue) and embed it:
   each block replaces the block of the same name in the output, or goes in before the first `:.std.*` block;
   `:.std.*` blocks are added at the end if missing.
3. Repeat until the queue is empty.

Whole blocks are copied. `bac` builds itself; the singlefile `bac.bat` gives byte-identical output to `bac.cmd`.

### 11.2 Release workflow

Releases are made by GitHub Actions, never by hand. The steps live in the index
(`batget-batchfile-repos/.github/workflows/package.yml` and `.github/scripts/package.sh`); every package has
only `.github/workflows/release.yml`, which calls them on push to `main`, on pull requests and by hand:

```yaml
jobs:
  package:
    uses: slnknrr-dev/batget-batchfile-repos/.github/workflows/package.yml@main
    secrets: inherit
```

On a `windows-latest` runner:

1. Check the record: the heading is an id, `kind`, `version` (`major.minor.patch`), no forbidden character,
   the table of `README_RU.md` equals the English one, every listed `bin`/`lib`/`files` exists.
2. Check that every `.cmd`, `.bat`, `.ps1` has CRLF line ends.
3. Check `depends` against the code (section 9): both directions, for `cli` and `lib`.
4. Download `batget.bat` and `bac.bat` from their releases at fixed tags; in a fresh banix root
   (`BANIX_ROOT`) install with batget what the code calls, then copy the package code into place.
5. For every command: `--help` (`/?` when `shim` is `no`) exits with `0`; `bac` builds `<bin>.bat`; the built file
   calls no library file and prints the same help. `bac` is built by its own `bac.cmd`.
   For `banix`, the committed `batget.bat` must equal the build of `bin/batget.cmd`.
6. `SHA256SUMS`: every installable file, then every built `.bat` (`<hash>  <path>`, no `*`).
7. The built files are kept as a run artifact on every run.
8. On `main` only: when the release `v<version>` does not exist, create it with the built files and
   `SHA256SUMS`. So a release is made by raising `version` in `README.md`; pushes without it only check and build.
9. After a release, when the secret `INDEX_TOKEN` is set in the package, send `repository_dispatch`
   `package-released` to the index.

### 11.2.1 Catalog

`batget-batchfile-repos/.github/workflows/packages.yml` rebuilds `README.md` and `README_RU.md` of the index
(`.github/scripts/catalog.sh`): on `package-released`, every hour at minute 17, when an override changes, and by
hand. It lists the repositories of the owner, adds the overrides, reads every record at its latest release (or the
default branch while there is none), groups packages by `category`, takes the summaries from `README.md` and
`README_RU.md`, and commits only when the catalog changed. A record that does not parse keeps its previous row
and leaves a warning in the run. Runs never overlap (`concurrency`).

`INDEX_TOKEN` is a fine-grained personal token with `Contents: write` on `batget-batchfile-repos` only,
stored as a secret in each package. Without it the catalog follows within an hour.

### 11.3 Bootstrap

The `bac` release needs `batget` (to install `argp`), and the `banix` release needs `bac` (to build `batget`).
Each takes the other's previous release at a fixed tag. The very first releases of both are built by hand
with the modular `bac.cmd` and published as `v0.1.0`.

A user with nothing installed runs, in the folder that will be the banix root:

```bat
curl -fsSLo batget.bat https://github.com/slnknrr-dev/banix-system-in-batchfile-for-sysadmin/releases/latest/download/batget.bat
batget install banix
.babin\batget install coreutils net-tools
```

## 12. Open questions

| question | options |
|---|---|
| `ps`, `feat` | part of `acct` for now (used by `id` and the `win*` packages); own lib packages later |
| Windows 7 and 65001 | old consoles may stop a batch file after `chcp 65001`; check on Windows 7 |
| Oldest Windows | `certutil -hashfile` needs Windows 7; XP would need another hash tool |
| `.ini/banix.db` | stays, or moves to `.var/` with a migration |
| Singlefile install | `batget install --single <id>`: release `.bat` files instead of the modular layout |
