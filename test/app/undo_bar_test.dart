import 'package:flutter_test/flutter_test.dart';
import 'package:zine/app/undo_bar.dart';
import 'package:zine/core/design_system/tokens/app_motion.dart';

void main() {
  testWidgets('Geri alınmazsa süre dolunca biter', (tester) async {
    final bar = UndoBar();
    addTearDown(bar.dispose);
    var undone = 0, expired = 0;
    bar.present(
      UndoEntry(
        message: 'm',
        onUndo: () => undone++,
        onExpire: () => expired++,
      ),
    );
    await tester.pump(AppMotion.undoVisible - const Duration(milliseconds: 1));
    expect(bar.entry, isNotNull);
    await tester.pump(const Duration(milliseconds: 1));
    expect(bar.entry, isNull);
    expect((undone, expired), (0, 1));
  });

  testWidgets('İptal et geri alır, bitiş işi çalışmaz', (tester) async {
    final bar = UndoBar();
    addTearDown(bar.dispose);
    var undone = 0, expired = 0;
    bar.present(
      UndoEntry(
        message: 'm',
        onUndo: () => undone++,
        onExpire: () => expired++,
      ),
    );
    bar.undo();
    await tester.pump(AppMotion.undoVisible);
    expect(bar.entry, isNull);
    expect((undone, expired), (1, 0));
  });

  testWidgets('Yenisi gelince eskisi biter', (tester) async {
    final bar = UndoBar();
    addTearDown(bar.dispose);
    final log = <String>[];
    bar.present(
      UndoEntry(message: 'a', onUndo: () {}, onExpire: () => log.add('a')),
    );
    bar.present(
      UndoEntry(message: 'b', onUndo: () {}, onExpire: () => log.add('b')),
    );
    expect(log, ['a']);
    expect(bar.entry?.message, 'b');
    await tester.pump(AppMotion.undoVisible);
    expect(log, ['a', 'b']);
  });
}
