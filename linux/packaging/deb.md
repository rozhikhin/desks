# Сборка `.deb`-пакета для Ubuntu Desktop (x64)

Инструкция собирает системный `.deb`-пакет `trello-clone` из релизного Flutter Linux-бандла без сторонних утилит — стандартным `dpkg-deb`.

## Что и куда устанавливает пакет

| Путь в системе | Назначение |
| --- | --- |
| `/opt/trello_clone/` | Исполняемый файл `trello_clone`, библиотеки `lib/` и ресурсы `data/` (`RPATH=$ORIGIN/lib`) |
| `/usr/bin/trello_clone` | Симлинк на `/opt/trello_clone/trello_clone` (запуск из терминала) |
| `/usr/share/applications/com.example.trello_clone.desktop` | Ярлык в меню приложений Ubuntu (`StartupWMClass=com.example.trello_clone`) |

Пользовательские данные пакет не трогает ни при установке, ни при обновлении, ни при удалении:

* База SQLite: `~/.local/share/com.example.trello_clone/app.db`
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
PKG="build/deb/trello-clone_${VERSION}_amd64"

rm -rf "$PKG"
mkdir -p \
  "$PKG/DEBIAN" \
  "$PKG/opt/trello_clone" \
  "$PKG/usr/bin" \
  "$PKG/usr/share/applications"

cp -a build/linux/x64/release/bundle/. "$PKG/opt/trello_clone/"
ln -s /opt/trello_clone/trello_clone "$PKG/usr/bin/trello_clone"
```

### 3. Создать метаданные `DEBIAN/control`

```bash
INSTALLED_SIZE=$(du -sk "$PKG/opt" | awk '{print $1}')

cat > "$PKG/DEBIAN/control" <<EOF
Package: trello-clone
Version: ${VERSION}
Section: utils
Priority: optional
Architecture: amd64
Installed-Size: ${INSTALLED_SIZE}
Depends: libgtk-3-0t64 | libgtk-3-0, libsecret-1-0
Recommends: gnome-keyring
Maintainer: Local Build <dev@localhost>
Description: Trello Clone — локальный офлайн-канбан
 Локальное десктопное приложение-канбан для Ubuntu Desktop
 с базой SQLite и хранением сессии в GNOME Keyring.
EOF
```

### 4. Создать ярлык `.desktop`

```bash
cat > "$PKG/usr/share/applications/com.example.trello_clone.desktop" <<'EOF'
[Desktop Entry]
Type=Application
Name=Доски
Comment=Локальный офлайн-канбан (Trello Clone)
Exec=/usr/bin/trello_clone
Terminal=false
Categories=Office;ProjectManagement;Utility;
StartupWMClass=com.example.trello_clone
EOF
```

### 5. Выставить права и упаковать `.deb`

```bash
chmod 0755 "$PKG/DEBIAN" "$PKG/opt/trello_clone/trello_clone"
chmod 0644 \
  "$PKG/DEBIAN/control" \
  "$PKG/usr/share/applications/com.example.trello_clone.desktop"

dpkg-deb --root-owner-group --build "$PKG"
```

Готовый файл появится по пути `build/deb/trello-clone_1.0.0_amd64.deb` (каталог `build/` уже в `.gitignore`).

## Установка, обновление и удаление

### Установка (или обновление новой версией)

```bash
sudo apt install ./build/deb/trello-clone_1.0.0_amd64.deb
```

Проверка содержимого и метаданных пакета до установки:

```bash
dpkg-deb --info build/deb/trello-clone_1.0.0_amd64.deb
dpkg-deb --contents build/deb/trello-clone_1.0.0_amd64.deb
```

### Запуск

* Из меню приложений Ubuntu: **«Доски»**
* Из терминала: `trello_clone`

### Удаление

```bash
sudo apt remove trello-clone
```

База `~/.local/share/com.example.trello_clone/app.db` и запись в GNOME Keyring при этом сохраняются. Если нужно удалить и локальные данные пользователя:

```bash
rm -rf ~/.local/share/com.example.trello_clone
```

## Опционально: добавить иконку приложения

Если позже добавите PNG-иконку (например, `256x256`):

1. Скопируйте её в `$PKG/usr/share/icons/hicolor/256x256/apps/com.example.trello_clone.png` (`chmod 0644`).
2. Добавьте в `.desktop`-файл строку `Icon=com.example.trello_clone`.
