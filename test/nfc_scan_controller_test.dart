import 'package:flutter_test/flutter_test.dart';
import 'package:katalogizator/data/catalog_store.dart';
import 'package:katalogizator/data/models/anchor.dart';
import 'package:katalogizator/data/models/box.dart';
import 'package:katalogizator/data/models/item.dart';
import 'package:katalogizator/data/nfc/nfc_scanner.dart';
import 'package:katalogizator/application/scan/scan_controller.dart';
import 'package:katalogizator/application/scan/scan_mode.dart';
import 'package:katalogizator/application/scan/scan_outcome.dart';

import 'support/fake_nfc_scanner.dart';

void main() {
  late CatalogStore store;
  late FakeNfcScanner scanner;
  late ScanController controller;
  late List<ScanOutcome> outcomes;
  late DateTime now;
  late Anchor anchorA;
  late Anchor anchorB;
  late Anchor anchorC;
  late Box boxA1;
  late Box boxC;
  late Box boxWithoutAnchor;
  late Item itemInBoxA1;
  late Item itemOnAnchorA;
  late Item itemInBoxWithoutAnchor;
  late Item itemWithoutAnchor;

  setUp(() {
    now = DateTime(2026, 12, 14, 12);
    store = CatalogStore();
    anchorA = store.addAnchor(name: 'A', nfcUid: 'G-A');
    anchorB = store.addAnchor(name: 'B', nfcUid: 'G-B');
    anchorC = store.addAnchor(name: 'C', nfcUid: 'G-C');
    store.setNeighbors(anchorA.id, <String>[anchorB.id]);
    boxA1 = store.addBox(name: 'A1', nfcUid: 'B-A1', anchorId: anchorA.id);
    store.addBox(name: 'A2', nfcUid: 'B-A2', anchorId: anchorA.id);
    store.addBox(name: 'B1', nfcUid: 'B-B1', anchorId: anchorB.id);
    boxC = store.addBox(name: 'C1', nfcUid: 'B-C1', anchorId: anchorC.id);
    boxWithoutAnchor = store.addBox(name: 'N', nfcUid: 'B-N');
    itemInBoxA1 = store.addItem(name: 'Кеды', boxId: boxA1.id);
    itemOnAnchorA = store.addItem(name: 'Сандалии', anchorId: anchorA.id);
    itemInBoxWithoutAnchor = store.addItem(
      name: 'Ботинки',
      boxId: boxWithoutAnchor.id,
    );
    itemWithoutAnchor = store.addItem(name: 'Тапки');
    scanner = FakeNfcScanner();
    controller = ScanController(scanner: scanner, store: store, now: () => now);
    outcomes = <ScanOutcome>[];
    controller.outcomes.listen(outcomes.add);
  });

  tearDown(() async {
    controller.dispose();
    await scanner.close();
  });

  Future<void> scan(String uid) async {
    scanner.scan(uid);
    await pumpEventQueue();
  }

  group('обычный режим', () {
    test('скан коробки открывает её содержимое', () async {
      await scan('B-C1');
      expect(outcomes.single, isA<OpenContentsOutcome>());
      expect((outcomes.single as OpenContentsOutcome).entity.id, boxC.id);
    });

    test('скан якоря открывает его содержимое', () async {
      await scan('G-C');
      expect((outcomes.single as OpenContentsOutcome).entity.id, anchorC.id);
    });

    test('незнакомая метка даёт меню', () async {
      await scan('UNKNOWN');
      expect(outcomes.single, isA<NewTagOutcome>());
      expect((outcomes.single as NewTagOutcome).uid, 'UNKNOWN');
    });
  });

  group('повторы', () {
    test(
      'та же метка в течение 1 секунды не применяется, но даёт повтор',
      () async {
        await scan('B-C1');
        now = now.add(const Duration(milliseconds: 999));
        await scan('B-C1');
        expect(outcomes, hasLength(2));
        expect(outcomes.last, isA<RepeatScanOutcome>());
        expect((outcomes.last as RepeatScanOutcome).scanned!.id, boxC.id);
        now = now.add(const Duration(milliseconds: 1));
        await scan('B-C1');
        expect(outcomes, hasLength(3));
        expect(outcomes.last, isA<OpenContentsOutcome>());
      },
    );

    test('окно подавления повтора — одна секунда', () {
      expect(ScanController.repeatWindow, const Duration(seconds: 1));
      expect(
        ScanController.searchRepeatWindow,
        const Duration(milliseconds: 800),
      );
    });

    test('разные метки не гасятся', () async {
      await scan('B-C1');
      await scan('B-B1');
      expect(outcomes, hasLength(2));
    });

    test(
      'во время паузы скан игнорируется и не запускает антидребезг',
      () async {
        controller.pause();
        await scan('B-C1');
        expect(outcomes, isEmpty);
        controller.resume();
        await scan('B-C1');
        expect(outcomes, hasLength(1));
      },
    );
  });

  group('определение соседей', () {
    test('скан известного соседа — подтверждение', () async {
      expect(controller.startNeighbors(anchorA.id), isTrue);
      await scan('G-B');
      final NeighborsScanOutcome o = outcomes.single as NeighborsScanOutcome;
      expect(o.kind, NeighborEventKind.confirmed);
      expect(o.anchor!.id, anchorB.id);
      expect(controller.mode, NeighborsScanMode(anchorA.id));
    });

    test('скан нового якоря добавляет соседа симметрично', () async {
      controller.startNeighbors(anchorA.id);
      await scan('G-C');
      final NeighborsScanOutcome o = outcomes.single as NeighborsScanOutcome;
      expect(o.kind, NeighborEventKind.added);
      expect(o.anchor!.id, anchorC.id);
      expect(store.anchorById(anchorA.id)!.neighborIds, contains(anchorC.id));
      expect(store.anchorById(anchorC.id)!.neighborIds, contains(anchorA.id));
    });

    test('скан коробки с якорем — как скан её якоря', () async {
      controller.startNeighbors(anchorA.id);
      await scan('B-C1');
      final NeighborsScanOutcome o = outcomes.single as NeighborsScanOutcome;
      expect(o.kind, NeighborEventKind.added);
      expect(o.anchor!.id, anchorC.id);
      expect(o.box!.id, boxC.id);
      expect(store.anchorById(anchorA.id)!.neighborIds, contains(anchorC.id));
      expect(store.anchorById(anchorC.id)!.neighborIds, contains(anchorA.id));
    });

    test('скан коробки без якоря ничего не меняет', () async {
      controller.startNeighbors(anchorA.id);
      await scan('B-N');
      final NeighborsScanOutcome o = outcomes.single as NeighborsScanOutcome;
      expect(o.kind, NeighborEventKind.boxWithoutAnchor);
      expect(o.box!.id, boxWithoutAnchor.id);
      expect(store.anchorById(anchorA.id)!.neighborIds, <String>[anchorB.id]);
    });

    test('незнакомая метка — неприменимо', () async {
      controller.startNeighbors(anchorA.id);
      await scan('UNKNOWN');
      expect(
        (outcomes.single as NeighborsScanOutcome).kind,
        NeighborEventKind.unknownTag,
      );
    });

    test('скан самого якоря не добавляет его соседом самому себе', () async {
      controller.startNeighbors(anchorA.id);
      await scan('G-A');
      final NeighborsScanOutcome o = outcomes.single as NeighborsScanOutcome;
      expect(o.kind, NeighborEventKind.selfRead);
      expect(store.anchorById(anchorA.id)!.neighborIds, <String>[anchorB.id]);
    });

    test('коробка самого якоря — тоже неприменимо', () async {
      controller.startNeighbors(anchorA.id);
      await scan('B-A1');
      final NeighborsScanOutcome o = outcomes.single as NeighborsScanOutcome;
      expect(o.kind, NeighborEventKind.selfRead);
      expect(o.box!.id, boxA1.id);
      expect(store.anchorById(anchorA.id)!.neighborIds, <String>[anchorB.id]);
    });

    test('режим остаётся до stopMode', () async {
      controller.startNeighbors(anchorA.id);
      await scan('G-B');
      expect(controller.mode, NeighborsScanMode(anchorA.id));
      controller.stopMode();
      expect(controller.mode, const NormalScanMode());
    });
  });

  group('режим поиска', () {
    test('без якоря поиск недоступен', () {
      expect(controller.canSearch(itemWithoutAnchor.id), isFalse);
      expect(controller.startSearch(itemWithoutAnchor.id), isFalse);
      expect(controller.canSearch(itemInBoxWithoutAnchor.id), isFalse);
      expect(controller.mode, const NormalScanMode());
    });

    test('скан коробки цели — бинго, режим завершается', () async {
      expect(controller.startSearch(itemInBoxA1.id), isTrue);
      await scan('B-A1');
      final SearchScanOutcome o = outcomes.single as SearchScanOutcome;
      expect(o.heat, SearchHeat.bingo);
      expect(o.scanned!.id, boxA1.id);
      expect(controller.mode, const NormalScanMode());
    });

    test('скан якоря коробки цели — горячо', () async {
      controller.startSearch(itemInBoxA1.id);
      await scan('G-A');
      expect((outcomes.single as SearchScanOutcome).heat, SearchHeat.hot);
    });

    test('скан соседнего якоря — тепло', () async {
      controller.startSearch(itemInBoxA1.id);
      await scan('G-B');
      expect((outcomes.single as SearchScanOutcome).heat, SearchHeat.warm);
    });

    test('чужой якорь — холодно', () async {
      controller.startSearch(itemInBoxA1.id);
      await scan('G-C');
      expect((outcomes.single as SearchScanOutcome).heat, SearchHeat.cold);
    });

    test('иная коробка оценивается по её якорю', () async {
      controller.startSearch(itemInBoxA1.id);
      await scan('B-A2');
      expect((outcomes.last as SearchScanOutcome).heat, SearchHeat.hot);
      await scan('B-B1');
      expect((outcomes.last as SearchScanOutcome).heat, SearchHeat.warm);
      await scan('B-C1');
      expect((outcomes.last as SearchScanOutcome).heat, SearchHeat.cold);
      await scan('B-N');
      expect((outcomes.last as SearchScanOutcome).heat, SearchHeat.miss);
    });

    test('незнакомая метка — промах', () async {
      controller.startSearch(itemInBoxA1.id);
      await scan('UNKNOWN');
      final SearchScanOutcome o = outcomes.single as SearchScanOutcome;
      expect(o.heat, SearchHeat.miss);
      expect(o.scanned, isNull);
    });

    test('вещь на якоре: скан её якоря — бинго', () async {
      controller.startSearch(itemOnAnchorA.id);
      await scan('G-A');
      final SearchScanOutcome o = outcomes.single as SearchScanOutcome;
      expect(o.heat, SearchHeat.bingo);
      expect(controller.mode, const NormalScanMode());
    });

    test('вещь на якоре: коробка этого якоря — горячо', () async {
      controller.startSearch(itemOnAnchorA.id);
      await scan('B-A2');
      expect((outcomes.single as SearchScanOutcome).heat, SearchHeat.hot);
    });

    test('скан получает время для журнала', () async {
      controller.startSearch(itemInBoxA1.id);
      now = now.add(const Duration(seconds: 5));
      await scan('G-C');
      expect((outcomes.last as SearchScanOutcome).time, now);
    });

    test('повтор в поиске даёт повтор и не меняет режим', () async {
      controller.startSearch(itemInBoxA1.id);
      await scan('G-C');
      now = now.add(const Duration(milliseconds: 799));
      await scan('G-C');
      expect(outcomes, hasLength(2));
      expect(outcomes.last, isA<RepeatScanOutcome>());
      expect(controller.mode, isA<SearchScanMode>());
      now = now.add(const Duration(milliseconds: 1));
      await scan('G-C');
      expect(outcomes, hasLength(3));
      expect(outcomes.last, isA<SearchScanOutcome>());
      expect(controller.mode, isA<SearchScanMode>());
    });

    test('после stopMode скан работает как обычный', () async {
      controller.startSearch(itemInBoxA1.id);
      controller.stopMode();
      expect(controller.mode, const NormalScanMode());
      await scan('B-C1');
      expect(outcomes.single, isA<OpenContentsOutcome>());
    });
  });

  group('быстрый выбор', () {
    test(
      'скан коробки в поле коробки вещи ставит её и завершает режим',
      () async {
        expect(
          controller.startQuickScan(
            QuickScanMode(QuickScanTarget.itemBox, itemOnAnchorA.id),
          ),
          isTrue,
        );
        await scan('B-C1');
        expect(outcomes.single, isA<QuickScanSuccessOutcome>());
        final Item item = store.itemById(itemOnAnchorA.id)!;
        expect(item.boxId, boxC.id);
        expect(item.anchorId, isNull);
        expect(controller.mode, const NormalScanMode());
      },
    );

    test('успешный быстрый скан отдаёт отмену привязки (FR-32)', () async {
      controller.startQuickScan(
        QuickScanMode(QuickScanTarget.itemBox, itemInBoxA1.id),
      );
      await scan('B-C1');

      final QuickScanSuccessOutcome outcome =
          outcomes.single as QuickScanSuccessOutcome;
      expect(outcome.undo, isNotNull);
      expect(store.itemById(itemInBoxA1.id)!.boxId, boxC.id);

      expect(outcome.undo!.undo(), isTrue);

      final Item item = store.itemById(itemInBoxA1.id)!;
      expect(item.boxId, boxA1.id);
      expect(item.anchorId, isNull);
      expect(controller.mode, const NormalScanMode());
    });

    test('скан не того вида ждёт подходящую метку', () async {
      final QuickScanMode mode = QuickScanMode(
        QuickScanTarget.itemBox,
        itemOnAnchorA.id,
      );
      controller.startQuickScan(mode);
      await scan('G-C');
      expect(outcomes.single, isA<QuickScanMissOutcome>());
      expect((outcomes.single as QuickScanMissOutcome).mode, mode);
      await scan('UNKNOWN');
      expect(outcomes, hasLength(2));
      final Item item = store.itemById(itemOnAnchorA.id)!;
      expect(item.anchorId, anchorA.id);
      expect(item.boxId, isNull);
      expect(controller.mode, mode);
    });

    test('скан другого якоря в поле якоря вещи снимает коробку', () async {
      controller.startQuickScan(
        QuickScanMode(QuickScanTarget.itemAnchor, itemInBoxA1.id),
      );
      await scan('G-C');
      final Item item = store.itemById(itemInBoxA1.id)!;
      expect(item.anchorId, anchorC.id);
      expect(item.boxId, isNull);
      expect(controller.mode, const NormalScanMode());
    });

    test('скан того же якоря в поле якоря вещи оставляет коробку', () async {
      controller.startQuickScan(
        QuickScanMode(QuickScanTarget.itemAnchor, itemInBoxA1.id),
      );
      await scan('G-A');
      final Item item = store.itemById(itemInBoxA1.id)!;
      expect(item.boxId, boxA1.id);
      expect(item.anchorId, isNull);
      expect((outcomes.single as QuickScanSuccessOutcome).undo, isNull);
      expect(controller.mode, const NormalScanMode());
    });

    test(
      'скан якоря у вещи в коробке без якоря ставит якорь коробке',
      () async {
        controller.startQuickScan(
          QuickScanMode(QuickScanTarget.itemAnchor, itemInBoxWithoutAnchor.id),
        );
        await scan('G-C');
        final Item item = store.itemById(itemInBoxWithoutAnchor.id)!;
        expect(item.boxId, boxWithoutAnchor.id);
        expect(item.anchorId, isNull);
        expect(store.boxById(boxWithoutAnchor.id)!.anchorId, anchorC.id);
        expect(controller.mode, const NormalScanMode());
      },
    );

    test('скан якоря в поле якоря коробки ставит его коробке', () async {
      controller.startQuickScan(
        QuickScanMode(QuickScanTarget.boxAnchor, boxWithoutAnchor.id),
      );
      await scan('G-C');
      expect(store.boxById(boxWithoutAnchor.id)!.anchorId, anchorC.id);
      expect(controller.mode, const NormalScanMode());
    });

    test('в поле коробки якорь не принимается', () async {
      final QuickScanMode mode = QuickScanMode(
        QuickScanTarget.itemBox,
        itemInBoxA1.id,
      );
      controller.startQuickScan(mode);
      await scan('G-A');
      expect((outcomes.single as QuickScanMissOutcome).mode, mode);
      expect(controller.mode, mode);
    });

    test('быстрый выбор недоступен для удалённой сущности', () async {
      await store.removeItem(itemInBoxA1.id);
      expect(
        controller.startQuickScan(
          QuickScanMode(QuickScanTarget.itemBox, itemInBoxA1.id),
        ),
        isFalse,
      );
      expect(controller.mode, const NormalScanMode());
    });
  });

  test('доступность NFC прокидывается из сканера', () async {
    scanner.availability = NfcAvailability.disabled;
    expect(await controller.checkAvailability(), NfcAvailability.disabled);
  });

  test('при выключенном NFC режимы не запускаются', () async {
    scanner.availability = NfcAvailability.disabled;
    await controller.refreshAvailability();
    expect(controller.availability, NfcAvailability.disabled);
    expect(controller.canScan, isFalse);
    expect(controller.startSearch(itemInBoxA1.id), isFalse);
    expect(controller.startNeighbors(anchorA.id), isFalse);
    expect(
      controller.startQuickScan(
        QuickScanMode(QuickScanTarget.itemBox, itemInBoxA1.id),
      ),
      isFalse,
    );
    expect(controller.mode, const NormalScanMode());
  });

  group('установка метки', () {
    test('свободная метка записывается якорю', () async {
      final Anchor anchor = store.addAnchor(name: 'Ручной якорь');
      expect(controller.startSetTag(anchor.id), isTrue);
      expect(controller.mode, SetTagScanMode(anchor.id));

      await scan('TAG-1');

      expect(store.anchorById(anchor.id)!.nfcUid, 'TAG-1');
      expect(controller.mode, const NormalScanMode());
      final SetTagSuccessOutcome outcome =
          outcomes.single as SetTagSuccessOutcome;
      expect(outcome.uid, 'TAG-1');
      expect(outcome.undo, isNotNull);
    });

    test('метка другой сущности не перезаписывается, режим ждёт', () async {
      final Box box = store.addBox(name: 'Ручная коробка');
      expect(controller.startSetTag(box.id), isTrue);

      await scan('G-A');
      expect(store.boxById(box.id)!.nfcUid, isNull);
      final SetTagConflictOutcome conflict =
          outcomes.single as SetTagConflictOutcome;
      expect(conflict.owner.id, anchorA.id);
      expect(controller.mode, SetTagScanMode(box.id));

      await scan('TAG-BOX');
      expect(store.boxById(box.id)!.nfcUid, 'TAG-BOX');
      expect(controller.mode, const NormalScanMode());
    });

    test('та же метка не меняет код и не даёт отмену', () async {
      final Anchor anchor = store.addAnchor(name: 'Якорь', nfcUid: 'SAME');
      expect(controller.startSetTag(anchor.id), isTrue);

      await scan('SAME');

      final SetTagSuccessOutcome outcome =
          outcomes.single as SetTagSuccessOutcome;
      expect(outcome.undo, isNull);
      expect(store.anchorById(anchor.id)!.nfcUid, 'SAME');
      expect(controller.mode, const NormalScanMode());
    });

    test('установка недоступна для вещи и при выключенном NFC', () async {
      expect(controller.startSetTag(itemInBoxA1.id), isFalse);

      scanner.availability = NfcAvailability.disabled;
      await controller.refreshAvailability();
      final Anchor anchor = store.addAnchor(name: 'Якорь');
      expect(controller.startSetTag(anchor.id), isFalse);
      expect(controller.mode, const NormalScanMode());
    });

    test('старт режима сбрасывает окно повтора', () async {
      await scan('G-A');
      expect(outcomes.single, isA<OpenContentsOutcome>());

      final Anchor anchor = store.addAnchor(name: 'Ручной якорь');
      expect(controller.startSetTag(anchor.id), isTrue);
      await scan('G-A');

      expect(outcomes.last, isA<SetTagConflictOutcome>());
      expect(controller.mode, SetTagScanMode(anchor.id));
    });
  });
}
