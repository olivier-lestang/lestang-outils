/* Lot 631: the z-order of the layers of a page, in ONE pure model.

   Today the drawing order of the marks is the implicit order of the
   list in the marks store. This file owns the explicit z-order
   operations of a future layer panel: bring to front, send to back,
   move one step forward or backward. The model works on a list of
   layer ids and answers a new list, so the tests walk it without a
   binding and the store can apply the answer with its undo ops.

   The base of the page ( the PDF content, the JPEG of a scanned
   document ) is NOT a layer of this list: it stays at the bottom of
   the stack whatever the operations do, the way ISO 32000 paints the
   annotations above the page content. There is no distant number to
   reserve: the ids of the list are the layers, nothing else.
    */

/// One of the four layer ordering commands of the panel.
enum LayerMove { front, forward, backward, back }

/// The z-order of the layers of one page, as a list of ids. The FIRST
/// id is the BOTTOM of the stack ( painted first ), the LAST id is the
/// TOP ( painted last ), the order of the /Annots array of the PDF.
///
/// Pure data and pure functions: no Flutter import. Every operation
/// answers a NEW [LayerOrder], the list it was given is never mutated.
class LayerOrder {
  const LayerOrder(this.ids);

  /// The layer ids, bottom first, top last.
  final List<String> ids;

  /// A copy of the order with [id] moved to the TOP of the stack.
  /// An unknown id, or an id already on top, answers unchanged.
  LayerOrder bringToFront(String id) => _move(id, ids.length - 1);

  /// A copy of the order with [id] moved to the BOTTOM of the stack,
  /// just above the page content. An unknown id, or an id already at
  /// the bottom, answers unchanged.
  LayerOrder sendToBack(String id) => _move(id, 0);

  /// A copy of the order with [id] moved ONE step toward the top.
  /// An unknown id, or an id already on top, answers unchanged.
  LayerOrder moveForward(String id) {
    final i = ids.indexOf(id);
    if (i < 0 || i == ids.length - 1) return this;
    return _move(id, i + 1);
  }

  /// A copy of the order with [id] moved ONE step toward the bottom.
  /// An unknown id, or an id already at the bottom, answers unchanged.
  LayerOrder moveBackward(String id) {
    final i = ids.indexOf(id);
    if (i <= 0) return this;
    return _move(id, i - 1);
  }

  /// Applies one of the four panel commands. Pure: the receiver is
  /// never mutated and an unknown id answers the same order.
  LayerOrder move(String id, LayerMove move) {
    switch (move) {
      case LayerMove.front:
        return bringToFront(id);
      case LayerMove.forward:
        return moveForward(id);
      case LayerMove.backward:
        return moveBackward(id);
      case LayerMove.back:
        return sendToBack(id);
    }
  }

  /// The new order with [id] at [to], the other ids kept in their
  /// relative order. An unknown id, or an id already at [to], answers
  /// unchanged.
  LayerOrder _move(String id, int to) {
    final i = ids.indexOf(id);
    if (i < 0 || i == to) return this;
    final next = ids.where((x) => x != id).toList();
    final seat = to > next.length ? next.length : to;
    next.insert(seat, id);
    return LayerOrder(next);
  }
}
