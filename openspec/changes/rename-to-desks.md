# Переименование проекта в Desks

Изменение уже принятого контракта идентификаторов приложения.

## Контракт

* `name`: `trello_clone` -> `desks`
* организация: `com.example` -> `ru.itwk`
* `APPLICATION_ID`: `com.example.trello_clone` -> `ru.itwk.desks`
* `BINARY_NAME`: `trello_clone` -> `desks`
* каталог данных на Ubuntu: `~/.local/share/com.example.trello_clone` -> `~/.local/share/ru.itwk.desks`
* корневой виджет: `TrelloApp` -> `DesksApp`
* название в документации и `.deb`: `Desks` (русский заголовок окна и экрана «Доски» не меняется)
* пакет `.deb`: `desks`, пути `/opt/desks/`, `/usr/bin/desks`, `/usr/share/applications/ru.itwk.desks.desktop`, `StartupWMClass=ru.itwk.desks`

## Существующие установки

Смена `APPLICATION_ID` переносит путь `app.db` и идентификатор записей GNOME Keyring. При обновлении старой установки пользователь либо входит заново, либо вручную переносит `app.db`.
