import '../../data/catalog_undo.dart';
import '../../data/models/anchor.dart';
import '../../data/models/box.dart';
import '../../data/models/entity.dart';
import 'scan_mode.dart';

/// Вердикт скана в режиме поиска «Бинго» (FR-21…FR-26).
enum SearchHeat { bingo, hot, warm, cold, miss }

/// Что произошло в режиме определения соседей (FR-135…FR-140).
enum NeighborEventKind {
  /// Якорь уже был в списке соседей — «✓».
  confirmed,

  /// Якорь добавлен в соседи — «+».
  added,

  /// Коробка без якоря — строка «коробка „X“ — без якоря».
  boxWithoutAnchor,

  /// Незнакомая метка — строка «(неприменимо)».
  unknownTag,

  /// Скан самого якоря (или его коробки) — «чтение самого себя».
  /// В соседи не применяется ни в каком случае.
  selfRead,
}

/// Результат обработки скана в текущем режиме для интерфейса.
sealed class ScanOutcome {
  const ScanOutcome();
}

/// Обычный режим: открыть экран содержимого известной сущности
/// (FR-83, FR-122, FR-191).
final class OpenContentsOutcome extends ScanOutcome {
  const OpenContentsOutcome(this.entity);

  final Entity entity;
}

/// Обычный режим: незнакомая метка — показать меню (FR-84).
final class NewTagOutcome extends ScanOutcome {
  const NewTagOutcome(this.uid);

  final String uid;
}

/// Режим поиска: строка журнала на карточке вещи (FR-132).
final class SearchScanOutcome extends ScanOutcome {
  const SearchScanOutcome({
    required this.uid,
    required this.heat,
    required this.time,
    this.scanned,
  });

  final String uid;

  /// Вердикт скана.
  final SearchHeat heat;

  /// Время скана (для строки журнала).
  final DateTime time;

  /// Отсканированная сущность; `null` — незнакомая метка.
  final Entity? scanned;
}

/// Режим определения соседей: строка лога и статус в списке (FR-135…FR-140).
final class NeighborsScanOutcome extends ScanOutcome {
  const NeighborsScanOutcome({
    required this.kind,
    required this.uid,
    this.anchor,
    this.box,
  });

  final NeighborEventKind kind;
  final String uid;

  /// Якорь, о котором строка лога: подтверждённый, добавленный или сам якорь.
  final Anchor? anchor;

  /// Отсканированная коробка, если скан был по ней.
  final Box? box;
}

/// Повторный скан той же метки в окне подавления (FR-151).
///
/// Повтор не применяется снова: он даёт только короткий тик и строку
/// «повтор» в журнале или логе.
final class RepeatScanOutcome extends ScanOutcome {
  const RepeatScanOutcome({
    required this.uid,
    required this.time,
    this.scanned,
  });

  final String uid;
  final DateTime time;

  /// Какая сущность соответствует метке; `null` — метка неизвестна.
  final Entity? scanned;
}

/// Быстрый скан поля получил не тот вид метки или неизвестную метку.
///
/// Режим продолжает ждать подходящую метку (FR-144, FR-145, FR-147).
final class QuickScanMissOutcome extends ScanOutcome {
  const QuickScanMissOutcome(this.mode);

  final QuickScanMode mode;
}

/// Быстрый скан поля получил подходящую метку и применил её.
final class QuickScanSuccessOutcome extends ScanOutcome {
  const QuickScanSuccessOutcome(this.mode, {this.undo});

  final QuickScanMode mode;

  /// Отмена изменения привязки; `null` — привязка не изменилась.
  final CatalogUndo? undo;
}

/// Установка метки: код записан якорю или коробке.
final class SetTagSuccessOutcome extends ScanOutcome {
  const SetTagSuccessOutcome(this.mode, {required this.uid, this.undo});

  final SetTagScanMode mode;
  final String uid;

  /// Отмена изменения метки; `null` — код уже совпадал.
  final CatalogUndo? undo;
}

/// Установка метки: отсканированный код уже принадлежит другой сущности.
final class SetTagConflictOutcome extends ScanOutcome {
  const SetTagConflictOutcome(
    this.mode, {
    required this.owner,
    required this.uid,
  });

  final SetTagScanMode mode;
  final Entity owner;
  final String uid;
}
