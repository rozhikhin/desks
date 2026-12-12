# CLAUDE.md

Полный свод правил для ИИ-агентов находится в [AGENTS.md](AGENTS.md) и [.cursor/rules/project.mdc](.cursor/rules/project.mdc). Прочитайте их перед началом работы.

## Обязательное правило синхронизации всех видов документации

При внесении **любых** изменений в код, интерфейс, схему БД, сборку, упаковку или список поддерживаемых платформ необходимо в этой же задаче обновить **все затронутые типы и форматы документации**:

1. **Спецификации OpenSpec:** `openspec/changes/`, `openspec/project.md`, `openspec/specs/`, `openspec/fixtures/`, `openspec/platforms/`, `openspec/tasks.md`.
2. **Документация репозитория:** `README.md`, `CHANGELOG.md`, `desks_flutter.md`, `linux/packaging/deb.md`, `docs/README.md`.
3. **Пользовательская документация (`.md` и `.pdf`) по всем затронутым платформам:** `docs/user/<platform>/user-guide.md` и `docs/user/<platform>/user-guide.pdf` (сейчас `linux-deb`).
4. **Руководство разработчика (`.md` и `.pdf`) по всем затронутым платформам:** `docs/developer/<platform>/developer-guide.md` и `docs/developer/<platform>/developer-guide.pdf` (сейчас `linux-deb`).
5. **Скриншоты и диаграммы:**
   * при изменениях UI — перегенерируйте скриншоты (`flutter test tool/capture_screenshots_test.dart` → `docs/screenshots/<platform>/*.png`);
   * при изменениях архитектуры/БД — перегенерируйте диаграммы (`python3 tool/generate_diagrams.py` → `docs/assets/diagrams/*.png`).
6. **Обязательная пересборка `.pdf`:** всегда запускайте `./tool/build_docs.sh` (или `./tool/build_docs.sh --with-screenshots` при правках интерфейса), чтобы файлы `.pdf` были полностью синхронизированы с `.md`.

## Быстрые команды проверки

```bash
dart format --output=none --set-exit-if-changed --line-length 80 lib test integration_test tool
dart analyze
flutter test --coverage
./tool/build_docs.sh
```
