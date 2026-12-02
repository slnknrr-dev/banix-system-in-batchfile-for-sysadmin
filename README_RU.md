# banix

Unix-подобное окружение для Windows на batch: раскладка корня и batget, его менеджер пакетов.

| field | value |
|---|---|
| kind | system |
| version | 0.1.0 |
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

batget всегда один файл, `batget.bat`. Проектирование: [BATGET_RND.md](BATGET_RND.md) (пакеты, записи в README, индекс, соглашение о вызове команд и библиотек, зависимости, релизы).

## Состояние

Проектирование и соглашение о вызове готовы и проверены; команды переносятся в свои пакеты. Сам batget ещё не выпущен.

## Лицензия

MIT, см. [LICENSE.md](LICENSE.md). English: [README.md](README.md).
