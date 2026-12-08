# banix

A Unix-like userland for Windows, written in batch: the root layout and batget, its package manager.

[![release](https://img.shields.io/github/v/release/slnknrr-dev/banix-system-in-batchfile-for-sysadmin?label=release&color=008b8b)](https://github.com/slnknrr-dev/banix-system-in-batchfile-for-sysadmin/releases/latest)
[![CI](https://github.com/slnknrr-dev/banix-system-in-batchfile-for-sysadmin/actions/workflows/release.yml/badge.svg)](https://github.com/slnknrr-dev/banix-system-in-batchfile-for-sysadmin/actions/workflows/release.yml)
[![packages](https://img.shields.io/badge/packages-49-30d5c8)](https://github.com/slnknrr-dev/batget-batchfile-repos)
[![license](https://img.shields.io/badge/license-MIT-008b8b)](LICENSE.md)

| field | value |
|---|---|
| kind | system |
| version | 0.2.2 |
| category | system |
| bin | `batget` |
| license | MIT |

![banix in cmd.exe: uname, uptime, free, systemctl, pgrep and ls on Windows](demo/tour.svg)

<sub>Real output. CI installs banix with batget, runs [demo/tour.txt](demo/tour.txt) and draws what the console printed; a line that fails stops the build.</sub>

banix gives Windows the commands a Linux administrator types without thinking, with their options, messages and exit codes: `ls`, `grep`, `sed`, `find`, `ps`, `top`, `systemctl`, `journalctl`, `crontab`, `ip`, `ifconfig`, `iptables`, `dig`, `useradd`, `sudo`, `tar` and over a hundred more. They are plain `cmd.exe` batch, or scripts for Windows Script Host that every Windows has: no installer, no runtime, no administrator rights except where Windows itself needs them.

## In numbers

| | |
|---|---|
| packages | 49, each in a repository of its own, listed in [the index](https://github.com/slnknrr-dev/batget-batchfile-repos) |
| commands | 135 |
| languages | batch, JScript, VBScript, PowerShell; one package may have several, batget picks the one Windows there can run |
| releases | every package: CI tests it as batget installs it and as one `.bat` file, then releases it |
| needs | Windows and `cmd.exe`; `curl.exe` or PowerShell to download |

## What is inside

| area | packages | commands |
|---|---|---|
| shell and text | [ash][], [textutils][], [diffutils][], [shellutils][] | `ash`, `cat grep sed cut tr sort uniq wc head tail tee`, `diff cmp patch`, `date env seq sleep printf` … |
| files | [fileutils][], [findutils][], [acl][], [archive][] | `ls cp mv rm mkdir ln chmod df du stat`, `find xargs`, `getfacl setfacl chown`, `tar zip unzip` |
| processes and services | [procps][], [systemd][], [journald][], [cron][], [at][], [sysstat][], [logrotate][], [lsof][] | `ps top kill pgrep free uptime watch`, `systemctl`, `journalctl`, `crontab`, `at`, `iostat vmstat sar`, `logrotate`, `lsof fuser` |
| system | [coreutils][], [util-linux][], [man][], [screenfetch][], [winupdate][] | `uname id whoami base64 sha256sum`, `lsblk lscpu lsusb mount dmesg`, `man apropos which`, `screenfetch`, `winupdate` |
| users | [shadow][], [adduser][], [sudo][] | `useradd passwd`, `adduser`, `sudo su` |
| network | [net-tools][], [iproute2][], [iptables][], [wireless-tools][], [inetutils][], [dnsutils][], [resolved][], [openssh][] | `ifconfig`, `ip ss`, `iptables`, `iwconfig`, `ping traceroute nc wget`, `host dig`, `resolvectl`, `ssh-copy-id` |
| Windows | [win][], [winold][], [winserv][] | Windows, Resource Kit and Server commands rebuilt in batch |
| vendors | [vendor][], [asus][] | `vendor`, `kbcolors` |
| for package authors | [bac][], [batpak][], [jslib][], [argp][], [bdb][], [cim][], [dt][], [ifname][], [acct][] | a compiler and a packer of batch files, and the libraries the commands share |

Two meta packages install the everyday sets in one go: `base` (a shell, files, text, processes, searching) and `net` (interfaces, routes, sockets, firewall, Wi-Fi, DNS).

## How it fits together

```mermaid
flowchart LR
  B["batget<br/>batget.bat"] -->|reads| I["index<br/>batget-batchfile-repos"]
  I -->|lists| P["packages<br/>*-for-pm_batget"]
  B -->|installs the sources<br/>at the release tag| R["banix root<br/>.babin .balib .ini .var"]
  P -->|depend on| L["libraries<br/>argp, jslib, ..."]
  P -->|CI: test, pack, release| G["GitHub releases"]
  G --> B
```

## batget

![batget in cmd.exe: search, install with dependencies, and which](demo/batget.svg)

```bat
curl -fsSLo batget.bat https://raw.githubusercontent.com/slnknrr-dev/banix-system-in-batchfile-for-sysadmin/HEAD/batget.bat
batget install banix base
```

Run in an empty folder, `batget install banix` makes that folder a banix root; put its `.babin` on `PATH`. `search` looks through ids and descriptions; `show` prints the description in the language of Windows (or `-L ru`, `-L en` ...), the fields, and where the package comes from. `install` lists every package with its dependencies and source and asks before it writes anything. batget installs the sources at the tag of the newest release; of equal versions it prefers batchfile, then vbscript, jscript, powershell, and skips what Windows there cannot run (`--impl` picks one).

batget is always one file, `batget.bat`, built by [bac][] from [bin/batget.cmd](bin/batget.cmd). Each command can also be built into one `.bat` that runs anywhere. Design: [BATGET_RND.md](BATGET_RND.md). What it took to make cmd do this, how equality with the first version was checked, and what it costs: [BANIX_RND.md](BANIX_RND.md).

## Who it is for

- **Administrators who think in Linux** and look after Windows machines too.
- **Locked-down machines**: no administrator rights, no WSL, no installers, PowerShell restricted by policy.
- **Old and minimal Windows**: Server Core, recovery and service environments, older releases.
- **Scripts you carry around**: a command is one `.bat` file that runs without banix.

## Why not something else

| | banix | Git Bash, MSYS2, Cygwin | busybox-w32 | WSL |
|---|---|---|---|---|
| install | none, or one `.bat` per command | an installer | one `.exe` | a Windows feature and admin rights |
| works where only built-in programs may run | yes | no | no | no |
| sees Windows as it is: services, event logs, adapters, firewall, accounts | yes | partly | partly | no, a Linux of its own |
| speed | slow, `cmd.exe` and Windows Script Host | fast | fast | fast |

Where those tools are allowed, they are faster. banix is for the machines where they are not, and for the parts of Windows they do not look at.

## Manuals

banix follows the options and messages of these projects; their manuals describe what the commands do. What a banix command does not have is listed in its README.

[GNU coreutils](https://www.gnu.org/software/coreutils/manual/coreutils.html) ·
[GNU grep](https://www.gnu.org/software/grep/manual/grep.html) ·
[GNU sed](https://www.gnu.org/software/sed/manual/sed.html) ·
[GNU findutils](https://www.gnu.org/software/findutils/manual/html_mono/find.html) ·
[GNU diffutils](https://www.gnu.org/software/diffutils/manual/diffutils.html) ·
[POSIX shell](https://pubs.opengroup.org/onlinepubs/9799919799/utilities/V3_chap02.html) ·
[procps](https://man7.org/linux/man-pages/man1/ps.1.html) ·
[util-linux](https://man7.org/linux/man-pages/man8/lsblk.8.html) ·
[iproute2](https://man7.org/linux/man-pages/man8/ip.8.html) ·
[systemd](https://man7.org/linux/man-pages/man1/systemctl.1.html) ·
[shadow](https://man7.org/linux/man-pages/man8/useradd.8.html) ·
[Linux man pages](https://man7.org/linux/man-pages/index.html)

## Layout

```
banix/
├─ .babin/        commands (shims on PATH, code in .babin/<package>/)
├─ .balib/        libraries (code in .balib/<package>/)
├─ <vendor>/      vendor scripts, such as asus/kbcolors.ps1
├─ .ini/          configuration, like /etc
└─ .var/          state, like /var/lib
```

## Black Water Goat

banix is part of Black Water Goat, a set of open-source tools for WinPE builds, written from scratch. Its other tools are in development.

## Status

Every banix command and library is in its own package, ported to the second calling convention and checked against the first version. batget works: update, search, show, install, remove, list.

## License

MIT, see [LICENSE.md](LICENSE.md). По-русски: [README_RU.md](README_RU.md).

[acct]: https://github.com/slnknrr-dev/acct-lib-in-batchfile-for-pm_batget
[acl]: https://github.com/slnknrr-dev/acl-cli-in-batchfile-for-pm_batget
[adduser]: https://github.com/slnknrr-dev/adduser-cli-in-batchfile-for-pm_batget
[archive]: https://github.com/slnknrr-dev/archive-cli-in-batchfile-for-pm_batget
[argp]: https://github.com/slnknrr-dev/argp-lib-in-batchfile-for-pm_batget
[ash]: https://github.com/slnknrr-dev/ash-cli-in-vbscript-for-pm_batget
[asus]: https://github.com/slnknrr-dev/asus-sys-in-powershell-for-pm_batget
[at]: https://github.com/slnknrr-dev/at-cli-in-batchfile-for-pm_batget
[bac]: https://github.com/slnknrr-dev/bac-cli-in-batchfile-for-pm_batget
[batpak]: https://github.com/slnknrr-dev/batpak-cli-in-batchfile-for-pm_batget
[bdb]: https://github.com/slnknrr-dev/bdb-lib-in-batchfile-for-pm_batget
[cim]: https://github.com/slnknrr-dev/cim-lib-in-batchfile-for-pm_batget
[coreutils]: https://github.com/slnknrr-dev/coreutils-cli-in-batchfile-for-pm_batget
[cron]: https://github.com/slnknrr-dev/cron-cli-in-jscript-for-pm_batget
[diffutils]: https://github.com/slnknrr-dev/diffutils-cli-in-jscript-for-pm_batget
[dnsutils]: https://github.com/slnknrr-dev/dnsutils-cli-in-jscript-for-pm_batget
[dt]: https://github.com/slnknrr-dev/dt-lib-in-batchfile-for-pm_batget
[fileutils]: https://github.com/slnknrr-dev/fileutils-cli-in-jscript-for-pm_batget
[findutils]: https://github.com/slnknrr-dev/findutils-cli-in-jscript-for-pm_batget
[ifname]: https://github.com/slnknrr-dev/ifname-lib-in-batchfile-for-pm_batget
[inetutils]: https://github.com/slnknrr-dev/inetutils-cli-in-batchfile-for-pm_batget
[iproute2]: https://github.com/slnknrr-dev/iproute2-cli-in-batchfile-for-pm_batget
[iptables]: https://github.com/slnknrr-dev/iptables-cli-in-batchfile-for-pm_batget
[journald]: https://github.com/slnknrr-dev/journald-cli-in-jscript-for-pm_batget
[jslib]: https://github.com/slnknrr-dev/jslib-lib-in-jscript-for-pm_batget
[logrotate]: https://github.com/slnknrr-dev/logrotate-cli-in-batchfile-for-pm_batget
[lsof]: https://github.com/slnknrr-dev/lsof-cli-in-powershell-for-pm_batget
[man]: https://github.com/slnknrr-dev/man-cli-in-batchfile-for-pm_batget
[net-tools]: https://github.com/slnknrr-dev/net-tools-cli-in-batchfile-for-pm_batget
[openssh]: https://github.com/slnknrr-dev/openssh-cli-in-batchfile-for-pm_batget
[procps]: https://github.com/slnknrr-dev/procps-cli-in-jscript-for-pm_batget
[resolved]: https://github.com/slnknrr-dev/resolved-cli-in-batchfile-for-pm_batget
[screenfetch]: https://github.com/slnknrr-dev/screenfetch-cli-in-batchfile-for-pm_batget
[shadow]: https://github.com/slnknrr-dev/shadow-cli-in-batchfile-for-pm_batget
[shellutils]: https://github.com/slnknrr-dev/shellutils-cli-in-jscript-for-pm_batget
[sudo]: https://github.com/slnknrr-dev/sudo-cli-in-batchfile-for-pm_batget
[sysstat]: https://github.com/slnknrr-dev/sysstat-cli-in-jscript-for-pm_batget
[systemd]: https://github.com/slnknrr-dev/systemd-cli-in-batchfile-for-pm_batget
[textutils]: https://github.com/slnknrr-dev/textutils-cli-in-jscript-for-pm_batget
[util-linux]: https://github.com/slnknrr-dev/util-linux-cli-in-jscript-for-pm_batget
[vendor]: https://github.com/slnknrr-dev/vendor-cli-in-batchfile-for-pm_batget
[win]: https://github.com/slnknrr-dev/win-cli-in-batchfile-for-pm_batget
[winold]: https://github.com/slnknrr-dev/winold-cli-in-batchfile-for-pm_batget
[winserv]: https://github.com/slnknrr-dev/winserv-cli-in-batchfile-for-pm_batget
[winupdate]: https://github.com/slnknrr-dev/winupdate-cli-in-vbscript-for-pm_batget
[wireless-tools]: https://github.com/slnknrr-dev/wireless-tools-cli-in-batchfile-for-pm_batget
