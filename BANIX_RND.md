# banix — research and design

Status: notes 0.1, written while porting banix to packages (December 2026).
The package manager is described separately in [BATGET_RND.md](BATGET_RND.md).

banix is a Unix-like userland for Windows written in plain `cmd.exe` batch: Linux commands with their options,
messages and exit codes, libraries shared between them, a compiler that turns a command and its libraries into one
file, and a package manager. This file records what had to be found out about cmd to make that work, how the
result was checked, and what it costs.

---

## 1. Why batch

`cmd.exe` is the one interpreter present on every Windows since NT, including machines where PowerShell scripts
are blocked by policy, nothing may be installed, and there are no administrator rights: locked-down office
machines, old servers, recovery environments. A command that is one `.bat` file runs there as is.

The price is a language without functions across files, without modules, with two expansion phases, and with a
parser that changes behaviour by file extension, line ends and code page. Most of this file is about that price.

## 2. Architecture in one page

```
.babin/<bin>.bat            shim: @"%~dp0<package>\<bin>.cmd" %*
.babin/<package>/<bin>.cmd  a command: handlers :arg[...], main, local blocks of argp
.balib/<lib>.bat            shim
.balib/<package>/<lib>.cmd  a library: dispatcher, public blocks, private blocks
```

- A command calls a library by file: `@call "%~dp0..\..\.balib\argp\argp.cmd" :.argp.step`.
- The first lines of a library are a dispatcher: if the first argument names a public block, shift it away and
  `goto` there; otherwise run the library as a command of its own.
- Results travel in the environment (`.<lib>.<name>` variables); there is no `setlocal` anywhere.
- Some blocks must run in the frame of the command and are carried by every command (section 3.2).
- `bac` compiles a command into one `.bat`: every library call becomes `call :label`, the library blocks are
  embedded, libraries called by libraries follow.
- batget installs the sources (not the compiled files) with their libraries; releases also carry the compiled
  files for use without banix.

## 3. What cmd does, and what banix does about it

Each entry: what cmd does, what breaks, what banix does. All were met in practice, most of them as a bug first.

### 3.1 Calls and arguments

| cmd does | what breaks | banix does |
|---|---|---|
| `call` expands `%` a second time and doubles `^` inside quotes | arguments passed through `call` arrive changed: `100%`, `a^b`, `"x^y"` | shims forward without `call` (`@"file" %*`); user data never goes as an argument of a library call, only through the environment; argp reads raw arguments in the command's own frame |
| `goto` and `call :label` look for labels only in the file that runs | a library cannot jump into a handler of the command; a command cannot call a label of a library | every library starts with a dispatcher; argp returns the label of the next handler and the command calls it |
| `call file.cmd :label` runs the file from its first line; `:label` is only `%1` | calling "a function" of another file does nothing special | the dispatcher turns `%1` into a `goto`, and shifts it away so the block sees its own arguments |
| labels of different files never clash; two equal labels in one file: the search goes down from the current line and wraps, the first hit wins | a compiled file with a block twice runs the wrong copy | `bac` replaces a block of the same name instead of adding a second one |
| inside `call :label`, `%0` is the label, but `%~f0`, `%~dp0`, `%~n0` still name the file | — | handlers and libraries use `%~dp0` freely |
| a command invoked without extension (`...\id -u`, or by name from `PATH`) gets `%~f0` without the extension | argp read its declarations from a file that does not exist and rejected every option; batget could fail to recognise itself and overwrite its running file | argp and batget try `%~f0`, then `%~f0.cmd`, then `%~f0.bat` |

### 3.2 Why every command carries part of argp

Three things can only happen in the command's own file: reading `%1`, `%2`, … unchanged; calling the handler
labels `:arg[...]`; and the labels handlers jump to (`.argp.next`, `.argp.take`, `.argp.stop`, …). So a command
carries about 65 lines: the parse loop and those labels. All matching, bundling, value taking and error messages
are calls into `argp.cmd`. Handlers written for the first, single-file version of argp work unchanged.

Raw arguments are captured with a trick older than banix: with `echo on` and `PROMPT=#`, the line
`for %%# in (%%#) do rem # %1 #` is echoed to a file exactly as cmd sees it, and the file is read back.

### 3.3 Exit codes

| cmd does | what breaks | banix does |
|---|---|---|
| in a `.cmd` file every successful `set` resets `ERRORLEVEL` to `0` (not in `.bat`) | an exit code set early is lost by the time the command ends | the code is kept in the variable `ERRORLEVEL` and turned into the real one by `:.std.err.out` at the very end (`cmd /c exit /b N`) |
| a handler runs inside `call` | `goto .std.err.out` in a handler only returns to the parse loop | handlers end the command through `.argp.stop`, `.argp.need` or `.argp.fail`, which set `.argp.halt`; the loop ends the command |

### 3.4 Parsing a line

| cmd does | what breaks | banix does |
|---|---|---|
| `%var%` is expanded for the whole line before any command of it runs | `set "x=%~1"&set "x=%x:~6%"` uses the old `x` | such pairs are split into two lines |
| `!var:a=b!` and `%var:a=b%` on an undefined variable do not give an empty string | a loop that waited for "no more changes" never ended | check `defined` before substituting |
| `@` must be the first character of a command | `>>file @echo x` is "'@echo' is not recognized" | `@>>file echo x` |
| a parenthesised block ends at the first unescaped `)`, also one that came from data | `ip` failed on the adapter `vEthernet (WSL (Hyper-V firewall))` (a bug of the first version too) | names are escaped (`^)`, `^<`, `^>`, `^|`, `^&`, `^^`) before they are echoed inside blocks |
| an empty variable inside a block leaves `(@ >NUL)` | the hook `(@%.argp.onexit% >NUL)` was a syntax error when unset, in every command | expand it late: `@call %%.argp.onexit%%` |
| `for /f ('"a" "b"')` strips the first and the last quote of the command | a command with a quoted path and quoted arguments falls apart | start the command with `@call` |
| a quote cannot be a delimiter inside `"tokens=… delims=…"` | parsing JSON by `"` | the unquoted form `tokens^=4^ delims^=^"`, or avoid quotes in patterns altogether (`.` in a `findstr` regex) |
| `@call` inside `for /f` doubles `^` in quoted arguments | `findstr "^…"` patterns stopped matching | no `^` in `findstr` patterns: `/b` for "at the start", `.*` instead of `^` for "every line" |

### 3.5 Files, encodings, consoles

| cmd does | what breaks | banix does |
|---|---|---|
| label search depends on CRLF; with LF line ends `goto`/`call :label` miss labels | files edited by Unix tools, or stored with LF in git, stop working | every `.cmd`, `.bat`, `.ps1` is CRLF; git stores them as is (`-text`), because batget downloads them through raw URLs exactly as stored; CI rejects LF |
| `find /n` (used to number lines) cuts lines longer than about 4000 characters | the compiler could lose the end of a long line | `bac` refuses to work on a file with such a line |
| the console shows bytes in its code page; READMEs are UTF-8 | localized descriptions turned into mojibake | batget switches to 65001 at start and back at every exit, including argument errors (`.argp.onexit`) |
| `findstr` reads command-line strings in the ANSI code page, files as bytes | a Cyrillic search word never matched a UTF-8 README | the word goes to `findstr` through a file (`/g:`) |
| the display language is not visible to batch | — | PowerShell `CurrentUICulture`, else the code page from `chcp` mapped to a language, else English |
| with `NoDefaultCurrentDirectoryInExePath` set, the current folder is not searched for commands | `batget.bat` in the current folder is "not recognized" | call `.\batget.bat`; inside banix every call has a full path |
| `echo` state is global and survives `call` | — | argp probes it once and restores it after every capture |

### 3.6 Around cmd

| fact | effect | banix does |
|---|---|---|
| `raw.githubusercontent.com` keeps a file up to five minutes (`max-age=300`) | records read right after a push are stale | installs come from release tags, which are new addresses |
| the GitHub API allows 60 requests an hour without a token | one request per package would not scale | one API call lists all repositories; everything else is raw or release URLs |
| `sha256sum` in Git Bash writes `hash *path` (binary mode) | batget did not find files in `SHA256SUMS` | CI writes `hash  path`; batget accepts both |
| `certutil -hashfile` exists from Windows 7 on | no hash check on XP | open question |
| one `curl -K` call can download many files | one process per file was slow | batget writes one config per step |

## 4. How equality with the first version was checked

The first version of banix was a set of single files. Every command was ported automatically (`.dev/migrate.pl`:
drop embedded library blocks, call libraries by file, move root-relative paths one level down, append argp's local
blocks) and then compared with its first version: the same arguments, the same environment (`BANIX_DB`,
`BANIX_DRYRUN=1`), output and exit code byte by byte.

| comparison | cases | identical | the rest |
|---|---|---|---|
| ported commands against the first version (options, errors, real runs of read-only commands) | 124 | 117 | 7 differ only in live data: Wi-Fi rate, free RAM, uptime, the clock |
| `--help`, `/?` and bad options after the exit-hook fix | 74 | 72 | 2 differ only in the clock |
| compiled `.bat` against the modular command (`--help`/`/?`) | 41 | 41 | — |
| `kbcolors` before and after splitting the ASUS part into `asus/kbcolors.ps1` (dry run, ATKACPI bytes) | 10 | 10 | — |
| `bac.bat` built by `bac.cmd`, then building a command | 1 | byte-identical | — |

Commands that change the system (`useradd`, `passwd`, `iptables -A`, `ifconfig eth0 …`, `kill`, …) were compared
only through `--help`, bad options and `BANIX_DRYRUN`; their real effect was not exercised on purpose.

## 5. Tests in CI

Every package may carry `test/<name>.cmd` with the expected output in `test/<name>.out`. CI runs each test twice:
on the modular commands and on the compiled ones. Tests do not depend on the machine:

- they compare banix with Windows itself where Windows has the same command (`where` against `where.exe`,
  `whoami` and `whoami /user` against `whoami.exe`, output and exit code);
- they compare with facts of the machine (`whoami` is `%USERNAME%`, `uname -n` is `%COMPUTERNAME%`, `id -un` is
  `whoami`, `id -u` is a number);
- or they run fully deterministic code (argp parse tables, `bdb` with special characters, `bac` building and
  running a small command).

They found three bugs on the first run, two of them already present in the first version: commands invoked
without extension lost their options (3.1), `ip` broke on adapter names with parentheses (3.4), and
`whoami /user` did not pad the SID column like Windows does.

## 6. What it costs

Measured on one laptop (Windows 11, NVMe), December 2026:

| operation | time |
|---|---|
| `bac` on `whoami` (about 350 lines with argp) | 11 s |
| `bac` on `batget` (about 900 lines) | 43 s |
| `bac` on all 41 commands | about 20 min |
| `batget update` (21 packages, one API call, one `curl -K`) | 14 s |
| `batget install coreutils` with `argp`, from releases with hash checks | about 15 s |
| CI of one package on `windows-latest` | 2 to 8 min |

`bac` is slow because it numbers every line with `find /n` and plans every block with `call`; cmd starts a new
parse for every `call`. A faster `bac` would read each file once.

## 7. Limits that stay

- `whoami /groups`, `/priv` and `/all` of the `win` package print less than Windows.
- Old consoles may stop a batch file after `chcp 65001`; banix has not been tried on Windows 7 or XP.
- `ps` and `feat` live in the `acct` package until they get packages of their own.
- The real effect of commands that change the system is checked by hand, not in CI.
