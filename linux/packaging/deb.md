# Сборка `.deb`-пакета для Ubuntu Desktop (x64)

Инструкция собирает системный `.deb`-пакет `desks` из релизного Flutter Linux-бандла без сторонних утилит — стандартным `dpkg-deb`.

## Что и куда устанавливает пакет

| Путь в системе | Назначение |
| --- | --- |
| `/opt/desks/` | Исполняемый файл `desks`, библиотеки `lib/` и ресурсы `data/` (`RPATH=$ORIGIN/lib`) |
| `/usr/bin/desks` | Симлинк на `/opt/desks/desks` (запуск из терминала) |
| `/usr/share/applications/ru.itwk.desks.desktop` | Ярлык в меню приложений Ubuntu (`StartupWMClass=ru.itwk.desks`) |
| `/usr/share/icons/hicolor/scalable/apps/ru.itwk.desks.svg` | Векторная иконка приложения (HiDPI) |
| `/usr/share/icons/hicolor/256x256/apps/ru.itwk.desks.png` | Растровая иконка 256×256 |

Пользовательские данные пакет не трогает ни при установке, ни при обновлении, ни при удалении:

* База SQLite: `~/.local/share/ru.itwk.desks/app.db`
* Ключ сессии `current_user_id`: GNOME Keyring (`libsecret` / `org.freedesktop.secrets`)

## Предварительные требования

На сборочной машине должны быть установлены Flutter Linux desktop toolchain, `dpkg-deb` (входит в `dpkg`) и системные dev-пакеты:

```bash
sudo apt-get install -y libsecret-1-dev libjsoncpp-dev
```

> **Совместимость `glibc`:** бинарник, собранный на Ubuntu 24.04, работает на Ubuntu 24.04 и новее. Если пакет нужен и для Ubuntu 22.04, собирайте его в среде Ubuntu 22.04.

## Пошаговая сборка `.deb`

Выполните команды из корня репозитория.

### 1. Собрать релизный бандл Flutter

```bash
flutter build linux --release
```

### 2. Подготовить структуру пакета

```bash
VERSION=1.0.0
PKG="build/deb/desks_${VERSION}_amd64"

rm -rf "$PKG"
mkdir -p \
  "$PKG/DEBIAN" \
  "$PKG/opt/desks" \
  "$PKG/usr/bin" \
  "$PKG/usr/share/applications" \
  "$PKG/usr/share/icons/hicolor/scalable/apps" \
  "$PKG/usr/share/icons/hicolor/256x256/apps"

cp -a build/linux/x64/release/bundle/. "$PKG/opt/desks/"
ln -s /opt/desks/desks "$PKG/usr/bin/desks"
cp linux/packaging/icons/ru.itwk.desks.svg \
  "$PKG/usr/share/icons/hicolor/scalable/apps/ru.itwk.desks.svg"
cp linux/packaging/icons/ru.itwk.desks.png \
  "$PKG/usr/share/icons/hicolor/256x256/apps/ru.itwk.desks.png"
```

### 3. Создать метаданные `DEBIAN/control`

```bash
INSTALLED_SIZE=$(du -sk "$PKG/opt" | awk '{print $1}')

cat > "$PKG/DEBIAN/control" <<EOF
Package: desks
Version: ${VERSION}
Section: utils
Priority: optional
Architecture: amd64
Installed-Size: ${INSTALLED_SIZE}
Depends: libgtk-3-0t64 | libgtk-3-0, libsecret-1-0
Recommends: gnome-keyring
Maintainer: Local Build <dev@localhost>
Description: Desks — локальный офлайн-канбан
 Локальное десктопное приложение-канбан для Ubuntu Desktop
 с базой SQLite и хранением сессии в GNOME Keyring.
EOF
```

### 4. Создать ярлык `.desktop`

```bash
cat > "$PKG/usr/share/applications/ru.itwk.desks.desktop" <<'EOF'
[Desktop Entry]
Type=Application
Name=Доски
Comment=Локальный офлайн-канбан (Desks)
Exec=/usr/bin/desks
Icon=ru.itwk.desks
Terminal=false
Categories=Office;ProjectManagement;Utility;
StartupWMClass=ru.itwk.desks
EOF
```

### 5. Выставить права и упаковать `.deb`

```bash
find "$PKG" -type d -exec chmod 0755 {} +
chmod 0755 "$PKG/opt/desks/desks"
chmod 0644 \
  "$PKG/DEBIAN/control" \
  "$PKG/usr/share/applications/ru.itwk.desks.desktop" \
  "$PKG/usr/share/icons/hicolor/scalable/apps/ru.itwk.desks.svg" \
  "$PKG/usr/share/icons/hicolor/256x256/apps/ru.itwk.desks.png"

dpkg-deb --root-owner-group --build "$PKG"
```

Готовый файл появится по пути `build/deb/desks_1.0.0_amd64.deb` (каталог `build/` уже в `.gitignore`).

## Хранение и публикация релизов (`.deb`)

Готовые `.deb`-пакеты **не коммитятся в git** (иначе бинарники раздуют историю репозитория), а каталог `build/deb/` удаляется при `flutter clean`. Релизные сборки разных версий хранятся в **GitHub / GitLab Releases** с привязкой к git-тегу:

1. После слияния протестированной ветки в `main` создайте аннотированный тег и отправьте его в удалённый репозиторий:

```bash
git checkout main
git tag -a "v${VERSION}" -m "Release ${VERSION}"
git push origin "v${VERSION}"
```

2. Посчитайте контрольную сумму собранного пакета:

```bash
(cd build/deb && sha256sum "desks_${VERSION}_amd64.deb" > "desks_${VERSION}_amd64.deb.sha256")
```

3. Опубликуйте релиз по тегу `v${VERSION}`, прикрепив `.deb`, файл `.sha256` и описание изменений из `CHANGELOG.md` (пример для GitHub CLI):

```bash
gh release create "v${VERSION}" \
  "build/deb/desks_${VERSION}_amd64.deb" \
  "build/deb/desks_${VERSION}_amd64.deb.sha256" \
  --title "Desks v${VERSION}" \
  --notes-from-tag
```

*(Либо скопируйте секцию версии из `CHANGELOG.md` в заметки релиза вручную / через `--notes-file`.)*

## Установка, обновление и удаление

### Установка

```bash
sudo apt install ./build/deb/desks_1.0.0_amd64.deb
```

Проверка содержимого и метаданных пакета до установки:

```bash
dpkg-deb --info build/deb/desks_1.0.0_amd64.deb
dpkg-deb --contents build/deb/desks_1.0.0_amd64.deb
```

### Обновление и откат

**Процесс выпуска новой версии:**

* Каждая новая версия разрабатывается в отдельной git-ветке от `main` (например, `feat/<name>` или `release/1.1.0`), а не напрямую в `main`.
* Для каждой версии ведётся журнал изменений в `CHANGELOG.md` (номер версии, дата, список добавленных возможностей, изменений и исправлений, а также заметки о миграциях БД при смене `schemaVersion`).
* Перед слиянием в `main` ветка полностью тестируется (`dart format`, `dart analyze`, `flutter test`, `flutter test -d linux integration_test/` и проверка собранного `.deb`). Только после успешной проверки ветка вливается в `main`.

1. Закройте запущенное приложение **«Доски»** перед обновлением.
2. Поднимите версию в `pubspec.yaml` (например, `1.1.0+2`), обновите `CHANGELOG.md` и задайте новое значение `VERSION` (например, `1.1.0`) при сборке `.deb` — оно попадает в `Version:` внутри `DEBIAN/control`.
3. Установите новый `.deb` поверх предыдущей версии:

```bash
sudo apt install ./build/deb/desks_1.1.0_amd64.deb
```

Если `Version` не менялась (например, пересборка той же `1.0.0`), используйте переустановку:

```bash
sudo apt install --reinstall ./build/deb/desks_1.0.0_amd64.deb
```

**Данные и миграции БД при обновлении:**

* `apt`/`dpkg` обновляет только системные файлы в `/opt/desks/`, `/usr/bin/desks` и `/usr/share/applications/ru.itwk.desks.desktop`.
* База `~/.local/share/ru.itwk.desks/app.db` и сессия в GNOME Keyring не затрагиваются — все доски и автологин сохраняются.
* Если в новой версии выросла `schemaVersion` базы, при первом запуске `DatabaseBootstrap` автоматически проверит целостность `app.db` (`PRAGMA quick_check`), сохранит резервную копию `~/.local/share/ru.itwk.desks/app.db.pre-migration-v<N>` и выполнит транзакционную миграцию.

**Откат на предыдущую версию:**

```bash
sudo apt install --allow-downgrades ./build/deb/desks_1.0.0_amd64.deb
```

Если новая версия уже успела мигрировать схему БД, перед запуском старой версии закройте приложение и замените `app.db` файлом `app.db.pre-migration-v<N>` (предварительно сохранив копию текущей `app.db`).

### Запуск

* Из меню приложений Ubuntu: **«Доски»**
* Из терминала: `desks`

### Удаление

```bash
sudo apt remove desks
```

База `~/.local/share/ru.itwk.desks/app.db` и запись в GNOME Keyring при этом сохраняются. Если нужно удалить и локальные данные пользователя:

```bash
rm -rf ~/.local/share/ru.itwk.desks
```

## Иконка приложения

Исходники лежат в `linux/packaging/icons/`:

* `ru.itwk.desks.svg` — векторная иконка (HiDPI);
* `ru.itwk.desks.png` — растровая иконка 256×256, производная от SVG.

Сборка `.deb` устанавливает их в тему `hicolor`:

* `/usr/share/icons/hicolor/scalable/apps/ru.itwk.desks.svg`
* `/usr/share/icons/hicolor/256x256/apps/ru.itwk.desks.png`

Ярлык привязывает иконку строкой `Icon=ru.itwk.desks`, а окно — классом `StartupWMClass=ru.itwk.desks`. Linux-раннер в `my_application_activate` вызывает `gtk_window_set_icon_name(window, APPLICATION_ID)`, чтобы окно подхватило установленную иконку `ru.itwk.desks` и на X11, и на Wayland.

Перегенерация PNG из SVG через системный `GdkPixbuf` (загрузчик SVG — `librsvg`):

```bash
python3 - <<'PY'
import gi

gi.require_version("GdkPixbuf", "2.0")
from gi.repository import GdkPixbuf

source = "linux/packaging/icons/ru.itwk.desks.svg"
target = "linux/packaging/icons/ru.itwk.desks.png"
pixbuf = GdkPixbuf.Pixbuf.new_from_file_at_size(source, 256, 256)
pixbuf.savev(target, "png", [], [])
PY
```

На Ubuntu нужны `gir1.2-gdkpixbuf-2.0` и `librsvg2-common`.

Если меню Ubuntu не показало новую иконку сразу, обновите кэш темы:

```bash
sudo gtk-update-icon-cache -f -t /usr/share/icons/hicolor
```
