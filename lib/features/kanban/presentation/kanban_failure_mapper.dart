import 'package:desks/features/kanban/domain/kanban_failure.dart';

/// Russian text for [failure], taken from the kanban spec tables.
///
/// Widgets call this function and do not keep their own copies of the
/// sentences. Exception messages are never parsed.
String mapKanbanFailureToMessage(KanbanFailure failure) {
  return switch (failure) {
    EmptyTitle() => 'Название не может быть пустым',
    TitleTooLong() => 'Название не может быть длиннее 100 символов',
    DescriptionTooLong() => 'Описание не может быть длиннее 2000 символов',
    InvalidColor() => 'Выберите цвет из палитры',
    BoardNotFound() => 'Доска не найдена',
    ListNotFound() => 'Колонка не найдена',
    CardNotFound() => 'Карточка не найдена',
    EmptyChecklistItemTitle() => 'Текст пункта чек-листа не может быть пустым',
    ChecklistItemTitleTooLong() =>
      'Текст пункта чек-листа не может быть длиннее 200 символов',
    ChecklistItemNotFound() => 'Пункт чек-листа не найден',
    DatabaseFailure() => 'Не удалось сохранить изменения',
  };
}
