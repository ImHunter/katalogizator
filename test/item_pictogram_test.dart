import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:katalogizator/features/catalog/item_pictogram.dart';

void main() {
  test('пиктограмма вещи различает фото, описание и тему', () {
    const Map<(bool, bool), String> states = <(bool, bool), String>{
      (false, false): 'empty',
      (true, false): 'photo',
      (false, true): 'text',
      (true, true): 'photo_text',
    };

    for (final MapEntry<(bool, bool), String> state in states.entries) {
      for (final Brightness brightness in Brightness.values) {
        expect(
          itemPictogramAsset(
            hasPhoto: state.key.$1,
            hasDescription: state.key.$2,
            brightness: brightness,
          ),
          'assets/icons/items/item_${state.value}_${brightness.name}.png',
        );
      }
    }
  });
}
