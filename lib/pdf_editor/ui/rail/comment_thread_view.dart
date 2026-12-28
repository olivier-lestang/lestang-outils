/* Lot 421: the thread and the message of the comments panel, the
   mockup as Flutter widgets, the frames and the metrics of the HTML
   page read one by one. The thread rides a 3 px frame of kBlack40
   around its whole body and its head wears the strip of the mockup:
   6 px of air, the pictogram of the kind in the colour of its
   object, the label in 12 px weight 600, the page and the count in
   10 px weight 600 pushed to the right, the chevron of the fold at
   the far right. The message reads 7 px of padding, its avatar 21
   px, its name in 12 px weight 600 on the baseline of its 10 px
   date, its words in 12 px on a 17 px line at 27 px of the head
   ( the inset of the avatar ), the quote of a highlight in 11 px
   italic behind a 2 px amber rule, and its buttons: 19 px tall,
   10 px weight 600, the kGray500 frame of the light theme, Save
   wearing the red of the primary buttons. A reply nests 12 px on
   the right and wears the 2 px frame of its depth ( 1 px from the
   third level ). The walks of the mockup ( the lock, the marking,
   the review states, the fold, the locate ) call the actions
   bundle, the store behind owns every rule, the view stays dumb.
   Lot 422: the card rides the shared FramedCard ( the head band
   follows the arc of the frame, the square corners of the band no
   longer cut the round ones ), the head of a message holds its
   avatar, its name, its date and its four buttons on ONE row ( the
   lock, the marking and the settings as 19 px squares, the status
   alone as a pill ), the thread in force wears the red of the
   charte on its frame and on the frames of its replies, a reply
   keeps 7 px of air from its siblings, and the settings wheel
   carries the Supprimer of a message and of the replies under it.
   The private state lives in comment_thread_view_state.dart, a part of
   this library: the public widget and its state keep the same imports and
   the implementation remains encapsulated.
    */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/pixel_snap.dart';
import 'package:lestang_outils/pdf_editor/model/comment_threads.dart';
import 'package:lestang_outils/pdf_editor/ui/shared/ink_badge.dart';
import 'package:lestang_outils/shared/framed_card.dart';
import 'package:lestang_outils/shared/palette_editor.dart';

part 'comment_thread_view_state.dart';

/// Lot 437: the composer of a reply reads a fixed height of five
/// lines of text.
const int kComposerLines = 5;
const double kComposerLineH = 15.0;

/// The gray border of the light theme ( the kGray500 of the
/// charte ), the border of every small button of the mockup.
const Color kThreadGray500 = Color(0xFF6B7280);

/// The kBlack40 of the charte: the frame of a thread, the frame of
/// a reply, the frame of a reply of reply.
const Color kThreadBlack40 = Color(0x40000000);

/// The dark twin of kBlack40, the frame of the threads in the dark
/// theme ( the 3a4350 of the mockup ).
const Color kThreadBlack40Dark = Color(0xFF3A4350);

/// The ground of an input of the panel ( the input-bg of the
/// mockup, light then dark ).
const Color kThreadInputBg = Color(0xFFFFFFFF);
const Color kThreadInputBgDark = Color(0xFF1F2630);

/// The border of an input of the panel ( the input-bd of the
/// mockup, light then dark ).
const Color kThreadInputBorder = Color(0xFFD7DBE1);
const Color kThreadInputBorderDark = Color(0xFF454F5C);

/// The strip of the head of a thread ( the --strip of the mockup,
/// light then dark ): a step above the panel, a step below the
/// messages.
const Color kThreadHeadBg = Color(0xFFF5F6F8);
const Color kThreadHeadBgDark = Color(0xFF1B2129);

/// The amber rule of the quote of a highlight.
const Color kThreadQuoteRule = Color(0xFFF1C40F);

/// The frame of one thread and of one reply.
Color threadFrame(bool dark) =>
    dark ? kThreadBlack40Dark : kThreadBlack40;

/// The wash of the head of a thread.
Color threadHeadWash(bool dark) => dark ? kThreadHeadBgDark : kThreadHeadBg;

/// The border of the small buttons of a message: kGray500 on the
/// light theme, the bd2 of the mockup on the dark one.
Color threadButtonBorder(bool dark, Palette p) =>
    dark ? p.borderStrong : kThreadGray500;

/// The ground of an input of the panel.
Color threadInputWash(bool dark) =>
    dark ? kThreadInputBgDark : kThreadInputBg;

/// The border of an input of the panel.
Color threadInputEdge(bool dark) =>
    dark ? kThreadInputBorderDark : kThreadInputBorder;

/// The ink the mockup paints black on the light theme: the name,
/// the words, the head, the count, the date, the quote and the
/// buttons.
Color threadInk(bool dark, Palette p) =>
    dark ? p.text : const Color(0xFF000000);

/// The wash of the marking when it is on: the light green of the
/// charte, the dark green of the dark theme.
Color threadMarkWash(bool dark) =>
    dark ? const Color(0xFF16351F) : const Color(0xFFE2F9E7);

/// The green of the checkmark of the marking.
Color threadMarkInk(bool dark) =>
    dark ? const Color(0xFF86EFAC) : const Color(0xFF166534);

/// The wash of the lock while the message stays locked: the pink of
/// the charte, the dark pink of the dark theme.
Color threadLockWash(bool dark) =>
    dark ? const Color(0xFF4A2833) : const Color(0xFFFDEEF2);

/// The dot of one review state, every state reads its colour.
Color threadStateDot(PdfReviewState state) {
  switch (state) {
    case PdfReviewState.none:
      return const Color(0xFFD97706);
    case PdfReviewState.accepted:
      return const Color(0xFF16A34A);
    case PdfReviewState.rejected:
      return const Color(0xFFDC2626);
    case PdfReviewState.cancelled:
      return const Color(0xFF6B7280);
    case PdfReviewState.completed:
      return const Color(0xFF2563EB);
  }
}

/// The wash of the pill of one review state ( the charte of the
/// mockup: kGreenSoft, kRedSoft, kAmberSoft, kBlueSoft, kGray100 ).
Color threadStateWash(PdfReviewState state) {
  switch (state) {
    case PdfReviewState.none:
      return const Color(0xFFECEEF2);
    case PdfReviewState.accepted:
      return const Color(0xFFEFFAF2);
    case PdfReviewState.rejected:
      return const Color(0xFFFDECEA);
    case PdfReviewState.cancelled:
      return const Color(0xFFFDF6E7);
    case PdfReviewState.completed:
      return const Color(0xFFEEF4FE);
  }
}

/// The ink of the pill of one review state.
Color threadStateInk(PdfReviewState state) {
  switch (state) {
    case PdfReviewState.none:
      return const Color(0xFF24292F);
    case PdfReviewState.accepted:
      return const Color(0xFF166534);
    case PdfReviewState.rejected:
      return const Color(0xFF991B1B);
    case PdfReviewState.cancelled:
      return const Color(0xFF78350F);
    case PdfReviewState.completed:
      return const Color(0xFF1E40AF);
  }
}

/// The strong colour of one review state, the one the menu fills
/// its pills with ( kBlack, kGreen, kRed, kAmber, kBlue ).
Color threadStateStrong(PdfReviewState state) {
  switch (state) {
    case PdfReviewState.none:
      return const Color(0xFF000000);
    case PdfReviewState.accepted:
      return const Color(0xFF166534);
    case PdfReviewState.rejected:
      return const Color(0xFF991B1B);
    case PdfReviewState.cancelled:
      return const Color(0xFF78350F);
    case PdfReviewState.completed:
      return const Color(0xFF1E40AF);
  }
}

/// The glyph of one review state ( the CSTICON of the mockup ).
IconData threadStateIcon(PdfReviewState state) {
  switch (state) {
    case PdfReviewState.none:
      return Icons.info_outline;
    case PdfReviewState.accepted:
      return Icons.check;
    case PdfReviewState.rejected:
      return Icons.close;
    case PdfReviewState.cancelled:
      return Icons.block;
    case PdfReviewState.completed:
      return Icons.done_all;
  }
}

/// The pictogram of one kind of thread.
IconData threadKindIcon(PdfThreadKind kind) {
  switch (kind) {
    case PdfThreadKind.highlight:
      return Icons.highlight_alt_outlined;
    case PdfThreadKind.note:
      return Icons.sticky_note_2_outlined;
    case PdfThreadKind.textbox:
      return Icons.notes;
    case PdfThreadKind.rect:
      return Icons.crop_square_outlined;
    case PdfThreadKind.ellipse:
      return Icons.circle_outlined;
    case PdfThreadKind.line:
      return Icons.horizontal_rule;
  }
}

/// The display flags of the settings wheel: the avatar, the lock,
/// the marking and the status pill read or hide, the flags ride
/// the whole panel ( the wheel of every thread walks them ).
class CommentDisplayFlags {
  const CommentDisplayFlags({
    this.avatar = true,
    this.lock = true,
    this.mark = true,
    this.status = true,
  });

  final bool avatar;
  final bool lock;
  final bool mark;
  final bool status;

  CommentDisplayFlags withFlag(String key, bool on) {
    switch (key) {
      case 'avatar':
        return CommentDisplayFlags(
            avatar: on, lock: lock, mark: mark, status: status);
      case 'lock':
        return CommentDisplayFlags(
            avatar: avatar, lock: on, mark: mark, status: status);
      case 'mark':
        return CommentDisplayFlags(
            avatar: avatar, lock: lock, mark: on, status: status);
      case 'status':
        return CommentDisplayFlags(
            avatar: avatar, lock: lock, mark: mark, status: on);
    }
    return this;
  }

  bool of(String key) {
    switch (key) {
      case 'avatar':
        return avatar;
      case 'lock':
        return lock;
      case 'mark':
        return mark;
      case 'status':
        return status;
    }
    return true;
  }
}

/// One thread of the comments panel with its messages and its
/// composers.
class CommentThreadView extends StatefulWidget {
  const CommentThreadView({
    super.key,
    required this.dark,
    required this.translator,
    required this.thread,
    required this.selfAuthor,
    required this.flags,
    this.actions,
    this.onDisplayFlag,
    this.onFocus,
    this.current = false,
  });

  final bool dark;
  final Translator translator;
  final PdfCommentThread thread;

  /// Lot 422: true while the thread is the one in force ( the object
  /// on the stage is the one of its anchor, or the user just tapped
  /// its title ): the frame of the thread and the frames of its
  /// replies wear the accent of the charte, the red kRedPrimary.
  final bool current;

  /// Lot 422: a tap on the title of the thread walks here first, the
  /// panel keeps the thread in force when its anchor is not an
  /// object of the page ( the note another editor wrote ).
  final VoidCallback? onFocus;

  /// The author of the session: their own words open on a tap.
  final String selfAuthor;

  /// The display flags of the settings wheel.
  final CommentDisplayFlags flags;

  /// The walks of the panel, null when nobody wired them.
  final CommentPanelActions? actions;

  /// Walks one display flag of the settings wheel ( the flags
  /// live in the panel, every thread shares them ).
  final void Function(String key, bool on)? onDisplayFlag;

  @override
  State<CommentThreadView> createState() => _CommentThreadViewState();
}

