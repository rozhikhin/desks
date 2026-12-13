# Встроенный шрифт Golos Text и десктопная типографика (`v1.3.1`)

Это предложение фиксирует перевод десктопного приложения Desks (`openspec/platforms/linux_flutter.md`) на локально встроенный шрифт **Golos Text** и калибровку типографики Material 3 для чтения на рабочем столе Linux без добавления сторонних pub-пакетов.

## Мотивация

1. **Единый предсказуемый шрифт без зависимости от системы и сети:** ранее приложение опиралось на системный fallback-шрифт Linux, что приводило к различиям в рендеринге кириллицы/латиницы между окружениями. Встраивание статических TTF-файлов **Golos Text** непосредственно в ассеты Flutter гарантирует одинаковый внешний вид офлайн и в `.deb`-пакете без использования пакетов вроде `google_fonts`.
2. **Отказ от избыточной мобильной разрядки Material 3:** стандартные значения `letterSpacing` (`+0.25 / +0.40`) из Material 3 рассчитаны на мобильные экраны и ослабляют плотность и читаемость текста на десктопе. Калибровка `AppTheme.light()` усиливает визуальную иерархию между заголовками окна/колонок, названиями карточек, превью описаний, полями ввода и кнопками.
3. **Согласованность всех корневых окон и документации:** единая тема `AppTheme.light()` должна применяться и в `DesksApp`, и на аварийном экране диагностики `DatabaseFatalErrorApp`, а скриншоты руководства пользователя должны рендериться тем же встроенным шрифтом **Golos Text**.

## Изменения контракта

1. **Встроенные статические шрифты и лицензия (`assets/fonts/`):**
   * В каталог `assets/fonts/` помещаются 4 статических (`variable=False`) TTF-файла **Golos Text** с полной поддержкой `en` и `ru` (веса `fc-query`: `80/100/180/200`):
     * `assets/fonts/GolosText-Regular.ttf` (`weight: 400`);
     * `assets/fonts/GolosText-Medium.ttf` (`weight: 500`);
     * `assets/fonts/GolosText-SemiBold.ttf` (`weight: 600`);
     * `assets/fonts/GolosText-Bold.ttf` (`weight: 700`).
   * Файл лицензии SIL Open Font License 1.1 (`assets/fonts/OFL-GolosText.txt`) включается в `assets:` в `pubspec.yaml` и регистрируется в `LicenseRegistry` через `AppTheme.registerLicenses()` при запуске в `main.dart`.
   * Семейство `GolosText` с весами `400`, `500`, `600`, `700` регистрируется в `pubspec.yaml` (`flutter: fonts:`). Сторонние пакеты (включая `google_fonts`) **не добавляются**.
2. **Калибровка десктопной типографики (`AppTheme.light()` в `lib/core/theme/app_theme.dart`):**
   * Глобально задаётся `fontFamily: 'GolosText'`.
   * `appBarTheme.titleTextStyle`: `fontFamily: 'GolosText'`, `fontSize: 19`, `fontWeight: FontWeight.w600`, `letterSpacing: -0.2`, `color: Color(0xFF181C20)` для стандартных `AppBar` (`/boards`, `/settings`). На цветных досках (`BoardDetailPage`, `/boards/:boardId`) `AppBar` явно передаёт `titleTextStyle: Theme.of(context).appBarTheme.titleTextStyle?.copyWith(color: foreground)`, чтобы заголовок доски наследовал контрастный `foregroundColor` (белый или чёрный в зависимости от яркости цвета доски), так как во Flutter `AppBar` не подставляет `foregroundColor` поверх непустого `appBarTheme.titleTextStyle`.
   * `titleMedium` (заголовки колонок): `fontSize: 15`, `fontWeight: FontWeight.w600`, `letterSpacing: -0.15`, `height: 1.3`, `color: Color(0xFF181C20)`.
   * `bodyLarge` (текст в полях ввода `TextField` и диалогах): `fontSize: 15`, `fontWeight: FontWeight.w400`, `letterSpacing: 0.0`, `height: 1.4`.
   * `bodyMedium` (названия карточек и основной текст): `fontSize: 14`, `fontWeight: FontWeight.w500`, `letterSpacing: -0.1`, `height: 1.35`, `color: Color(0xFF181C20)`.
   * `bodySmall` (превью описания карточки и вторичные подписи): `fontSize: 12.5`, `fontWeight: FontWeight.w400`, `letterSpacing: 0.0`, `height: 1.4`.
   * `labelLarge` (кнопки `TextButton`/`FilledButton`, в т. ч. «Добавить карточку», «Добавить колонку»): `fontSize: 13.5`, `fontWeight: FontWeight.w500`, `letterSpacing: 0.0`.
   * Оба корневых приложения (`DesksApp` и `DatabaseFatalErrorApp`) используют `AppTheme.light()`.
3. **Скриншоты документации (`tool/capture_screenshots_test.dart`):**
   * Генератор скриншотов загружает все 4 начертания `GolosText` напрямую из `assets/fonts/GolosText-*.ttf` через `FontLoader('GolosText')`, чтобы все 19 скриншотов документации рендерились настоящим встроенным шрифтом **Golos Text**.
4. **Версия и схема БД:**
   * Версия приложения: `1.3.1+7` (`pubspec.yaml`, `AppInfo.version = '1.3.1'`).
   * Схема БД остаётся `schemaVersion = 3` без миграций.

## Влияние на файлы и документацию

* `assets/fonts/GolosText-{Regular,Medium,SemiBold,Bold}.ttf`, `assets/fonts/OFL-GolosText.txt`.
* `pubspec.yaml` (`1.3.1+7`, `flutter: assets:` и `fonts:`), `lib/core/config/app_info.dart` (`1.3.1`).
* `lib/core/theme/app_theme.dart`, `lib/main.dart`, `lib/features/kanban/presentation/pages/board_detail_page.dart`.
* `test/core/theme/app_theme_test.dart`, `test/features/kanban/presentation/board_detail_page_test.dart`.
* `tool/capture_screenshots_test.dart`, `docs/screenshots/linux-deb/*.png`.
* `openspec/platforms/linux_flutter.md`, `desks_flutter.md`, `CHANGELOG.md`, `README.md`, `docs/README.md`, `linux/packaging/deb.md`, `docs/user/linux-deb/user-guide.{md,pdf}`, `docs/developer/linux-deb/developer-guide.{md,pdf}`.
