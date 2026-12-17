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
/// its count. The rail ( [pri] 2 ) walks the calmest shard that
/// holds the document, and prefers a shard behind the front on a
/// tie ( lot 429: the front walks first in the loop, an idle front
/// used to win the equality of the pending count and every
/// thumbnail landed on the stage ). A dead shard never serves, and
/// a shard without the
/// document serves when [able] says it can open that document on
/// demand ( the lazy flag of the lot 418 ): the shard pays the open
/// once, then it holds the document like the others. The answer is
/// -1 when nothing is eligible: the caller keeps its front shard
/// and lets its render fail, the retries of the tile road cover the
/// gap of a respawn.
int pickShard({
  required int front,
  required int pri,
  required List<bool> hasDoc,
  required List<bool> dead,
  required List<int> pending,
  List<bool>? able,
}) {
  var best = -1;
  var bestPending = 0;
  var bestBehind = false;
  for (var i = 0;
      i < hasDoc.length && i < dead.length && i < pending.length;
      i++) {
    if (dead[i]) continue;
    /* lot 418: a live shard that does not hold the document yet may
       open it on demand ( able ), it serves then like the one that
       holds it */
    final holds =
        hasDoc[i] || (able != null && i < able.length && able[i]);
    if (!holds) continue;
    if (pri <= 1 && i == front) return front;
    if (best < 0) {
      best = i;
      bestPending = pending[i];
      bestBehind = i != front;
      continue;
    }
    if (pending[i] < bestPending) {
      best = i;
      bestPending = pending[i];
      bestBehind = i != front;
      continue;
    }
    /* lot 429: the front walks first in this loop, so an idle front
       won the equality of the pending count and the rail ( pri 2 )
       never left the stage. A shard behind takes the tie. */
    if (pending[i] == bestPending && !bestBehind && i != front) {
      best = i;
      bestBehind = true;
    }
  }
  return best;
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
