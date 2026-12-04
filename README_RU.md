# banix

Unix-подобное окружение для Windows на batch: раскладка корня и batget, его менеджер пакетов.

| field | value |
|---|---|
| kind | system |
| version | 0.2.1 |
| category | system |
| bin | `batget` |
| license | MIT |

banix даёт Windows команды, которые администратор Linux набирает не задумываясь: `ifconfig`, `ip`, `iptables`, `iwconfig`, `useradd`, `passwd`, `adduser`, `id`, `whoami`, `uname`, `screenfetch` — с их опциями, сообщениями и кодами выхода. Всё — обычный batch для `cmd.exe`: без установщика, без среды выполнения, без прав администратора, кроме случаев, где их требует сама Windows.

## Раскладка

```
banix/
├─ .babin/        команды (обёртки в PATH, код в .babin/<пакет>/)
├─ .balib/        библиотеки (код в .balib/<пакет>/)
├─ <vendor>/      скрипты производителей, например asus/kbcolors.ps1
├─ .ini/          настройки, как /etc
└─ .var/          состояние, как /var/lib
```

## Пакеты

Каждая команда живёт в своём репозитории и ставится через batget. Список — в индексе:
[batget-batchfile-repos](https://github.com/slnknrr-dev/batget-batchfile-repos).

```bat
batget install net-tools
```

Любую команду можно собрать в один `.bat`, который работает где угодно, с помощью [bac](https://github.com/slnknrr-dev/bac-cli-in-batchfile-for-pm_batget).

## batget

```bat
curl -fsSLo batget.bat https://raw.githubusercontent.com/slnknrr-dev/banix-system-in-batchfile-for-sysadmin/HEAD/batget.bat
batget search network
batget show net-tools
batget install net-tools
```

`search` ищет по id и описаниям; `show` печатает описание на языке Windows (или `-L ru`, `-L en` ...), поля и откуда ставится пакет: его репозиторий, язык и релиз, и на каких ещё языках он написан. batget ставит исходники на теге новейшего релиза; при равных версиях предпочитает batchfile, затем vbscript, jscript, powershell и пропускает то, что эта Windows не умеет запускать (`--impl` выбирает реализацию). `install` перечисляет каждый пакет с зависимостями и источником и спрашивает, прежде чем что-то записать. В пустой папке `batget install banix` делает её корнем banix.

batget всегда один файл, `batget.bat`, его собирает bac из [bin/batget.cmd](bin/batget.cmd). Проектирование: [BATGET_RND.md](BATGET_RND.md). Что пришлось узнать о cmd, как проверялось равенство с первой версией и сколько это стоит: [BANIX_RND.md](BANIX_RND.md) (пакеты, записи в README, индекс, соглашение о вызове команд и библиотек, зависимости, релизы).

## Состояние

Каждая команда и библиотека banix — в своём пакете, переведена на второе соглашение о вызове и сверена с первой версией. batget работает: update, search, show, install, remove, list.

## Лицензия

MIT, см. [LICENSE.md](LICENSE.md). English: [README.md](README.md).
