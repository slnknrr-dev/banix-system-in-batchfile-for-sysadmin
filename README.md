# banix

A Unix-like userland for Windows, written in batch: the root layout and batget, its package manager.

| field | value |
|---|---|
| kind | system |
| version | 0.1.0 |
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

batget is always one file, `batget.bat`. Design: [BATGET_RND.md](BATGET_RND.md) (packages, records in README files, the index, the calling convention of commands and libraries, dependencies, releases).

## Status

Design and the calling convention are settled and tested; the commands are being moved into their packages. batget itself is not released yet.

## License

MIT, see [LICENSE.md](LICENSE.md). По-русски: [README_RU.md](README_RU.md).
