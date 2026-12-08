# banix

Unix-подобное окружение для Windows на batch: раскладка корня и batget, его менеджер пакетов.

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

![banix в cmd.exe: uname, uptime, free, systemctl, pgrep и ls в Windows](demo/tour.svg)

<sub>Настоящий вывод. CI ставит banix через batget, выполняет [demo/tour.txt](demo/tour.txt) и рисует то, что напечатала консоль; строка, которая не сработала, останавливает сборку.</sub>

banix даёт Windows команды, которые администратор Linux набирает не задумываясь, с их опциями, сообщениями и кодами выхода: `ls`, `grep`, `sed`, `find`, `ps`, `top`, `systemctl`, `journalctl`, `crontab`, `ip`, `ifconfig`, `iptables`, `dig`, `useradd`, `sudo`, `tar` и ещё больше сотни. Это обычный batch для `cmd.exe` или сценарии для Windows Script Host, который есть в любой Windows: без установщика, без среды выполнения, без прав администратора, кроме случаев, где их требует сама Windows.

## В цифрах

| | |
|---|---|
| пакетов | 49, у каждого свой репозиторий, список — в [индексе](https://github.com/slnknrr-dev/batget-batchfile-repos) |
| команд | 135 |
| языки | batch, JScript, VBScript, PowerShell; у пакета может быть несколько реализаций, batget берёт ту, что эта Windows умеет запускать |
| релизы | у каждого пакета: CI проверяет его так, как ставит batget, и одним `.bat`, потом выпускает релиз |
| нужно | Windows и `cmd.exe`; для загрузки — `curl.exe` или PowerShell |

## Что внутри

| область | пакеты | команды |
|---|---|---|
| оболочка и текст | [ash][], [textutils][], [diffutils][], [shellutils][] | `ash`, `cat grep sed cut tr sort uniq wc head tail tee`, `diff cmp patch`, `date env seq sleep printf` … |
| файлы | [fileutils][], [findutils][], [acl][], [archive][] | `ls cp mv rm mkdir ln chmod df du stat`, `find xargs`, `getfacl setfacl chown`, `tar zip unzip` |
| процессы и службы | [procps][], [systemd][], [journald][], [cron][], [at][], [sysstat][], [logrotate][], [lsof][] | `ps top kill pgrep free uptime watch`, `systemctl`, `journalctl`, `crontab`, `at`, `iostat vmstat sar`, `logrotate`, `lsof fuser` |
| система | [coreutils][], [util-linux][], [man][], [screenfetch][], [winupdate][] | `uname id whoami base64 sha256sum`, `lsblk lscpu lsusb mount dmesg`, `man apropos which`, `screenfetch`, `winupdate` |
| пользователи | [shadow][], [adduser][], [sudo][] | `useradd passwd`, `adduser`, `sudo su` |
| сеть | [net-tools][], [iproute2][], [iptables][], [wireless-tools][], [inetutils][], [dnsutils][], [resolved][], [openssh][] | `ifconfig`, `ip ss`, `iptables`, `iwconfig`, `ping traceroute nc wget`, `host dig`, `resolvectl`, `ssh-copy-id` |
| Windows | [win][], [winold][], [winserv][] | команды Windows, Resource Kit и Windows Server, пересобранные на batch |
| производители | [vendor][], [asus][] | `vendor`, `kbcolors` |
| авторам пакетов | [bac][], [batpak][], [jslib][], [argp][], [bdb][], [cim][], [dt][], [ifname][], [acct][] | компилятор и упаковщик batch-файлов и библиотеки, общие для команд |

Два мета-пакета ставят повседневные наборы разом: `base` (оболочка, файлы, текст, процессы, поиск) и `net` (интерфейсы, маршруты, сокеты, файрвол, Wi-Fi, DNS).

## Как это устроено

```mermaid
flowchart LR
  B["batget<br/>batget.bat"] -->|читает| I["индекс<br/>batget-batchfile-repos"]
  I -->|перечисляет| P["пакеты<br/>*-for-pm_batget"]
  B -->|ставит исходники<br/>на теге релиза| R["корень banix<br/>.babin .balib .ini .var"]
  P -->|зависят от| L["библиотек<br/>argp, jslib, ..."]
  P -->|CI: тесты, паки, релиз| G["релизы GitHub"]
  G --> B
```

## batget

![batget в cmd.exe: поиск, установка с зависимостями и which](demo/batget.svg)

```bat
curl -fsSLo batget.bat https://raw.githubusercontent.com/slnknrr-dev/banix-system-in-batchfile-for-sysadmin/HEAD/batget.bat
batget install banix base
```

В пустой папке `batget install banix` делает её корнем banix; её `.babin` добавьте в `PATH`. `search` ищет по id и описаниям; `show` печатает описание на языке Windows (или `-L ru`, `-L en` ...), поля и откуда ставится пакет. `install` перечисляет каждый пакет с зависимостями и источником и спрашивает, прежде чем что-то записать. batget ставит исходники на теге новейшего релиза; при равных версиях предпочитает batchfile, затем vbscript, jscript, powershell и пропускает то, что эта Windows не умеет запускать (`--impl` выбирает реализацию).

batget всегда один файл, `batget.bat`, его собирает [bac][] из [bin/batget.cmd](bin/batget.cmd). Любую команду тоже можно собрать в один `.bat`, который работает где угодно. Проектирование: [BATGET_RND.md](BATGET_RND.md). Что пришлось узнать о cmd, как проверялось равенство с первой версией и сколько это стоит: [BANIX_RND.md](BANIX_RND.md).

## Кому это нужно

- **Администраторам, которые думают в Linux** и при этом обслуживают Windows.
- **На закрытых машинах**: без прав администратора, без WSL, без установщиков, с PowerShell, ограниченным политикой.
- **На старых и урезанных Windows**: Server Core, среды восстановления и обслуживания, старые выпуски.
- **Для скриптов, которые носят с собой**: команда — один `.bat`, который работает и без banix.

## Почему не что-то другое

| | banix | Git Bash, MSYS2, Cygwin | busybox-w32 | WSL |
|---|---|---|---|---|
| установка | не нужна, или один `.bat` на команду | установщик | один `.exe` | компонент Windows и права администратора |
| работает там, где разрешены только встроенные программы | да | нет | нет | нет |
| видит Windows как есть: службы, журналы событий, адаптеры, файрвол, учётные записи | да | отчасти | отчасти | нет, у него свой Linux |
| скорость | медленно: `cmd.exe` и Windows Script Host | быстро | быстро | быстро |

Где эти инструменты разрешены, они быстрее. banix — для машин, где их нет, и для тех частей Windows, на которые они не смотрят.

## Справка

banix повторяет опции и сообщения этих проектов; их руководства описывают, что делают команды. Чего в команде banix нет, перечислено в её README.

[GNU coreutils](https://www.gnu.org/software/coreutils/manual/coreutils.html) ·
[GNU grep](https://www.gnu.org/software/grep/manual/grep.html) ·
[GNU sed](https://www.gnu.org/software/sed/manual/sed.html) ·
[GNU findutils](https://www.gnu.org/software/findutils/manual/html_mono/find.html) ·
[GNU diffutils](https://www.gnu.org/software/diffutils/manual/diffutils.html) ·
[оболочка POSIX](https://pubs.opengroup.org/onlinepubs/9799919799/utilities/V3_chap02.html) ·
[страницы man на OpenNet](https://www.opennet.ru/man.shtml) ·
[страницы man Linux](https://man7.org/linux/man-pages/index.html)

## Раскладка

```
banix/
├─ .babin/        команды (обёртки в PATH, код в .babin/<пакет>/)
├─ .balib/        библиотеки (код в .balib/<пакет>/)
├─ <vendor>/      скрипты производителей, например asus/kbcolors.ps1
├─ .ini/          настройки, как /etc
└─ .var/          состояние, как /var/lib
```

## Black Water Goat

banix — часть Black Water Goat, набора открытых инструментов для сборок WinPE, написанных с нуля. Остальные его инструменты в разработке.

## Состояние

Каждая команда и библиотека banix — в своём пакете, переведена на второе соглашение о вызове и сверена с первой версией. batget работает: update, search, show, install, remove, list.

## Лицензия

MIT, см. [LICENSE.md](LICENSE.md). English: [README.md](README.md).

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
