/* The pure policy of the pool of the render workers ( lot 230 ).
   The size of the pool and the routing of one render answer here,
   free of any engine import: the test suite walks every decision
   of the pool without a process and without a worker. The facade
   of pdf_render_client.dart feeds the live state of its shards,
   the functions never touch a field of the client.
   Lot 231 adds the pages worth prefetching behind the stage.
   Lot 418 adds the lazy flag of the shards behind ( able ).
   SPDX-License-Identifier: MIT. */

/// The number of the shards of the pool ( lot 230 ). The front
/// shard owns the page on stage, two shards behind share the rail
/// on the machines that hold them: pdfium keeps one thread per
/// document, the pool of processes answers what one worker cannot
/// ( the industry walks the same road: the bindings of pdfium
/// spawn a pool of workers for the same reason ). The machines of
/// two cores keep the pool at two ( the shard of the stage plus
/// one ), the machines of four cores and more ask three.
int poolSizeFor(int cores) {
  if (cores <= 0) return 2;
  return cores >= 4 ? 3 : 2;
}

/// The shard that serves one render ( lot 230 ). [front] owns the
/// page on stage: the requests of the user ( [pri] 0, the page on
/// stage, and 1, the neighbours of the implicit scrolling ) walk it
/// even when it carries work, their latency reads the user before
/// its count.
///
/// Lot 475: one document, one shard. The shards that hold the
/// document walk first, and the rail ( [pri] 2 ) takes the calmest
/// of them, a shard behind on a tie ( lot 429: the front walks
/// first in the loop, an idle front used to win the equality of the
/// pending count and every thumbnail landed on the stage ). A shard
/// that does not hold the document serves only when no live shard
/// holds it, and the front opens it then: the first opener owns the
/// copy, the rail rides on that same copy. Before the lot, three
/// shards opened the same document, three clear copies in three
/// processes and three analyses of pdfium for the same pages. The
/// industry keeps one worker per document ( the worker of pdf.js,
/// the renderer of Chromium ) and queues the pages inside it; the
/// pool still serves two documents, two tabs, on two shards. The
/// price of the lot reads honest: the rail of one document queues
/// behind the page of the same document, never in front of it ( the
/// queue of the tiles keeps the stage first, lot 463 ).
///
/// A dead shard never serves, and a shard that cannot open the
/// document ( dead, refused ) leaves the work to the front. The
/// answer is -1 when nothing is eligible: the caller keeps its front
/// shard and lets its render fail, the retries of the tile road
/// cover the gap of a respawn.
int pickShard({
  required int front,
  required int pri,
  required List<bool> hasDoc,
  required List<bool> dead,
  required List<int> pending,
  List<bool>? able,
}) {
  var count = hasDoc.length;
  if (dead.length < count) count = dead.length;
  if (pending.length < count) count = pending.length;

  /* the calmest of the shards that serve, over the count the three
     lists share: [holders] reads the shards that hold the document,
     the others read the shards that may open it on demand */
  int calmest({required bool holders}) {
    var best = -1;
    var bestPending = 0;
    var bestBehind = false;
    for (var i = 0; i < count; i++) {
      if (dead[i]) continue;
      final serves = holders
          ? hasDoc[i]
          : (able != null && i < able.length && able[i]);
      if (!serves) continue;
      if (pri <= 1 && i == front) return front;
      if (best < 0 || pending[i] < bestPending) {
        best = i;
        bestPending = pending[i];
        bestBehind = i != front;
        continue;
      }
      /* lot 429: the front walks first in this loop, so an idle
         front won the equality of the pending count and the rail
         ( pri 2 ) never left the stage. A shard behind takes the
         tie. */
      if (pending[i] == bestPending && !bestBehind && i != front) {
        best = i;
        bestBehind = true;
      }
    }
    return best;
  }

  /* lot 475: the holder of the document walks first, whatever the
     pending count of a colder shard */
  final holder = calmest(holders: true);
  if (holder >= 0) return holder;
  /* no live shard holds it: the front opens the document, and the
     copy it pays is the only one of the pool */
  if (front < 0 || front >= count || dead[front]) return calmest(holders: false);
  if (able == null) return -1;
  if (front < able.length && able[front]) return front;
  return calmest(holders: false);
}
/// The pages worth prefetching behind the page on stage ( lot
/// 231 ): the two neighbours of the continuous view, the next
/// page first ( the scroll walks down most of the time ). The
/// prefetch rides at pri 1, behind the stage and never in front
/// of it, the tile cache keeps the answers of the pages the
/// user walks to.
List<int> prefetchNeighbours(int page, int pageCount) {
  /* lot 415: the pages of the protocol are 1..pageCount, and the
     bounds of this function were read as if the first page were 0:
     "page - 1 >= 0" let page 0 through, the worker answered
     "doc.pages[-1]" and threw a RangeError, and "page + 1 < pageCount"
     hid the LAST page behind the same off-by-one. The log of the
     15/12 carries 55 "jpeg refused: RangeError ... -1" for it, and
     the neighbour of the first page was never prefetched on a
     two-page file ( 2 < 2 is false ). */
  if (pageCount <= 1 || page < 1) return const [];
  final out = <int>[];
  if (page + 1 <= pageCount) out.add(page + 1);
  if (page - 1 >= 1) out.add(page - 1);
  return out;
}

/// The place of an ask in the queue of the tiles ( lot 463 ): the
/// highest priority leaves first, the order of arrival breaks the
/// ties inside one priority. [waiting] holds the priorities of the
/// asks already queued, the answer is the index the newcomer takes.
int queueIndexFor(List<int> waiting, int pri) {
  for (var i = 0; i < waiting.length; i++) {
    if (pri < waiting[i]) return i;
  }
  return waiting.length;
}

/// True when the pool should sleep ( lot 245 ): no document open
/// and the last activity older than [timeout]. The watch of the
/// folders and the watchdog of the confinement keep walking on
/// their own slow clock, the poll of the answers alone sleeps.
bool idleSleepDue({
  required bool anyOpen,
  required DateTime lastActivity,
  required DateTime now,
  Duration timeout = const Duration(minutes: 5),
}) {
  if (anyOpen) return false;
  return now.difference(lastActivity) >= timeout;
}
