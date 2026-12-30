/* Lot 631: the tests of the pure z-order model of the layers.

   Every test ensures its own preconditions, whichever shard carries
   it, and checks that the operations never mutate the list they were
   given.
    */
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor/model/layer_order.dart';

void main() {
  group('Lot 631 layer order', () {
    LayerOrder order() => const LayerOrder(['a', 'b', 'c']);

    test('bringToFront moves the id to the top, the others keep their order', () {
      expect(order().bringToFront('a').ids, ['b', 'c', 'a']);
      expect(order().bringToFront('b').ids, ['a', 'c', 'b']);
    });

    test('sendToBack moves the id to the bottom, just above the page', () {
      expect(order().sendToBack('c').ids, ['c', 'a', 'b']);
      expect(order().sendToBack('b').ids, ['b', 'a', 'c']);
    });

    test('moveForward and moveBackward move ONE step', () {
      expect(order().moveForward('a').ids, ['b', 'a', 'c']);
      expect(order().moveBackward('c').ids, ['a', 'c', 'b']);
    });

    test('the edges and the unknown ids answer unchanged', () {
      expect(order().moveForward('c').ids, ['a', 'b', 'c']);
      expect(order().moveBackward('a').ids, ['a', 'b', 'c']);
      expect(order().bringToFront('zz').ids, ['a', 'b', 'c']);
      expect(order().sendToBack('zz').ids, ['a', 'b', 'c']);
    });

    test('the operations never mutate the list they were given', () {
      final ids = ['a', 'b', 'c'];
      final original = LayerOrder(ids);
      original.bringToFront('a');
      original.sendToBack('c');
      original.moveForward('a');
      original.moveBackward('c');
      expect(ids, ['a', 'b', 'c']);
      expect(original.ids, ['a', 'b', 'c']);
    });
  });
}
