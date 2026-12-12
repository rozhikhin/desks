# Документация Desks

Этот каталог содержит пользовательскую и разработческую документацию проекта **Desks** в двух синхронных форматах — **Markdown (`.md`)** и **PDF (`.pdf`)**, структурированную по поддерживаемым платформам.

## Матрица платформ и руководств

| Платформа | Статус | Руководство пользователя | Руководство разработчика | Скриншоты |
| --- | --- | --- | --- | --- |
| **Linux — `.deb`** (Ubuntu 22.04 / 24.04 LTS, `x64`, Flutter Desktop) | **Актуально (`v1.0.2`)** | [Markdown](user/linux-deb/user-guide.md) / [PDF](user/linux-deb/user-guide.pdf) | [Markdown](developer/linux-deb/developer-guide.md) / [PDF](developer/linux-deb/developer-guide.pdf) | [screenshots/linux-deb/](screenshots/linux-deb/) |
| Будущие платформы (Web Symfony, Windows, macOS, др. форматы Linux) | *Планируется* | `user/<platform>/user-guide.{md,pdf}` | `developer/<platform>/developer-guide.{md,pdf}` | `screenshots/<platform>/` |

## Связанные источники в репозитории

* [../openspec/project.md](../openspec/project.md) — продуктовый устав и единый источник правды (SSOT) для всех платформ (`openspec/specs/`, `openspec/fixtures/`, `openspec/platforms/`).
* [../desks_flutter.md](../desks_flutter.md) — детальная архитектура Flutter/DDD и план этапов реализации.
* [../linux/packaging/deb.md](../linux/packaging/deb.md) — пошаговая сборка, публикация, обновление и откат `.deb`-пакета.
* [../CHANGELOG.md](../CHANGELOG.md) — журнал изменений по версиям и миграциям `schemaVersion`.
* [../AGENTS.md](../AGENTS.md) / [../CLAUDE.md](../CLAUDE.md) / [../.cursor/rules/project.mdc](../.cursor/rules/project.mdc) — правила сопровождения кода и документации для ИИ-агентов.

## Пересборка скриншотов, диаграмм и PDF

Все бинарные артефакты документации (скриншоты, диаграммы и `.pdf`) воспроизводимо генерируются из исходников:

```bash
# 1. Пересобрать диаграммы и все .pdf из .md:
./tool/build_docs.sh

# 2. Полная пересборка вместе со скриншотами Flutter UI (при изменениях интерфейса):
./tool/build_docs.sh --with-screenshots
```

Отдельные этапы:

```bash
flutter test tool/capture_screenshots_test.dart   # 11 реальных скриншотов UI -> docs/screenshots/linux-deb/
python3 tool/generate_diagrams.py                 # диаграммы DDD и ER -> docs/assets/diagrams/
python3 tool/build_docs_pdf.py                    # конвертация .md -> .pdf
```

## Правило синхронности документации

При внесении любых изменений в проект (код, UI, схема БД, сборка, релизы, поддержка новых платформ) разработчик и ИИ-агенты обязаны обновлять **все затронутые типы документации** — спецификации `openspec/`, `CHANGELOG.md`, `README.md`, руководства пользователя и разработчика по затронутым платформам в формате **`.md`**, актуальные скриншоты и диаграммы, а затем обязательно пересобирать соответствующие **`.pdf`**-файлы.
