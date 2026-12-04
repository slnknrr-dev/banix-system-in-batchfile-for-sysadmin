# banix

A Unix-like userland for Windows, written in batch: the root layout and batget, its package manager.

| field | value |
|---|---|
| kind | system |
| version | 0.2.1 |
| category | system |
| bin | `batget` |
| license | MIT |

banix gives Windows the commands a Linux administrator types without thinking: `ifconfig`, `ip`, `iptables`, `iwconfig`, `useradd`, `passwd`, `adduser`, `id`, `whoami`, `uname`, `screenfetch`, with their options, messages and exit codes. Everything is plain `cmd.exe` batch: no installer, no runtime, no administrator rights except where Windows itself needs them.

## Layout

```
banix/
├─ .babin/        commands (shims on PATH, code in .babin/<package>/)
├─ .balib/        libraries (code in .balib/<package>/)
├─ <vendor>/      vendor scripts, such as asus/kbcolors.ps1
├─ .ini/          configuration, like /etc
└─ .var/          state, like /var/lib
```

## Packages

Every command lives in its own repository and comes in through batget. The list is the index:
[batget-batchfile-repos](https://github.com/slnknrr-dev/batget-batchfile-repos).

```bat
batget install net-tools
```

Each command can also be built into one `.bat` that runs anywhere, with [bac](https://github.com/slnknrr-dev/bac-cli-in-batchfile-for-pm_batget).

## batget

```bat
curl -fsSLo batget.bat https://raw.githubusercontent.com/slnknrr-dev/banix-system-in-batchfile-for-sysadmin/HEAD/batget.bat
batget search network
batget show net-tools
batget install net-tools
```

`search` looks through ids and descriptions; `show` prints the description in the language of Windows (or `-L ru`, `-L en` ...), the fields, and where the package comes from: its repository, its language and release, and the other languages it is written in. batget installs the sources at the tag of the newest release; of equal versions it prefers batchfile, then vbscript, jscript, powershell, and skips what Windows there cannot run (`--impl` picks one). `install` lists every package with its dependencies and source and asks before it writes anything. Run in an empty folder, `batget install banix` makes that folder a banix root.

batget is always one file, `batget.bat`, built by bac from [bin/batget.cmd](bin/batget.cmd). Design: [BATGET_RND.md](BATGET_RND.md). What it took to make cmd do this, how equality with the first version was checked, and what it costs: [BANIX_RND.md](BANIX_RND.md) (packages, records in README files, the index, the calling convention of commands and libraries, dependencies, releases).

## Status

Every banix command and library is in its own package, ported to the second calling convention and checked against the first version. batget works: update, search, show, install, remove, list.

## License

MIT, see [LICENSE.md](LICENSE.md). По-русски: [README_RU.md](README_RU.md).
