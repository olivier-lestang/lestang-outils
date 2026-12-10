/* Lot 340: the rotation handle of the framed objects. The angle
   walks whole degrees ( 0..359, never a decimal in the model nor
   in the file ), the drag snaps to the multiples of 90 inside its
   tolerance, the upright frame of the object never moves ( the
   axis aligned box of the corners answers the /Rect ), the
   appearance of the stamper bakes the angle into its cm ( the
   integer coefficients of the quarter turns, four decimals for
   the other angles, no float dust, no minus zero ) and /Rotation
   rides along for the other editors ( Foxit and PDF-XChange write
   it, Adobe answers /Rotate, PXC carries fractionary values ).
   SPDX-License-Identifier: MIT. */

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor_v2/model/pdf_marks.dart';
import 'package:lestang_outils/pdf_editor_v2/model/marks_store.dart';
import 'package:lestang_outils/pdf_editor_v2/model/pdf_mark_annots.dart';
import 'package:lestang_outils/pdf_format/pdf_annots.dart';

void main() {
  test('norm360 keeps the angle inside 0..359', () {
    expect(norm360(0), 0);
    expect(norm360(30), 30);
    expect(norm360(359), 359);
    expect(norm360(360), 0);
    expect(norm360(390), 30);
    expect(norm360(-30), 330);
    expect(norm360(-360), 0);
    expect(norm360(-390), 330);
  });

  test('snappedRotation pulls the multiples of 90 inside the tolerance',
      () {
    expect(snappedRotation(88), 90);
    expect(snappedRotation(92), 90);
    expect(snappedRotation(87), 90);
    expect(snappedRotation(178), 180);
    expect(snappedRotation(183), 180);
    expect(snappedRotation(359), 0);
    expect(snappedRotation(1), 0);
    expect(snappedRotation(0), 0);
    expect(snappedRotation(90), 90);
    expect(snappedRotation(-92), 270);
    expect(snappedRotation(44), 44);
  });

  test('rotatedPoint walks clockwise in the display frame', () {
    /* the point above the centre walks east at a quarter, west at
       three quarters, under at the half */
    expect(rotatedPoint(60, 35, 90, 60, 45)[0], closeTo(70, 1e-6));
    expect(rotatedPoint(60, 35, 90, 60, 45)[1], closeTo(45, 1e-6));
    expect(rotatedPoint(60, 35, 180, 60, 45)[0], closeTo(60, 1e-6));
    expect(rotatedPoint(60, 35, 180, 60, 45)[1], closeTo(55, 1e-6));
    expect(rotatedPoint(60, 35, 270, 60, 45)[0], closeTo(50, 1e-6));
    expect(rotatedPoint(60, 35, 270, 60, 45)[1], closeTo(45, 1e-6));
    expect(rotatedPoint(60, 35, 0, 60, 45), [60, 35]);
  });

  test('markAabb keeps the smallest box of the turned corners', () {
    final plain = const PdfMarkModel(
        type: PdfMarkType.rect, page: 1, x: 10, y: 20, w: 100, h: 50);
    expect(markAabb(plain), [10, 20, 110, 70]);
    /* the quarter turn of a 100 x 50 frame answers a 50 x 100 box
       centred on the same centre */
    final q = const PdfMarkModel(
        type: PdfMarkType.rect,
        page: 1,
        x: 10,
        y: 20,
        w: 100,
        h: 50,
        rotation: 90);
    final bb = markAabb(q);
    expect(bb[0], closeTo(35, 1e-6));
    expect(bb[1], closeTo(-5, 1e-6));
    expect(bb[2], closeTo(85, 1e-6));
    expect(bb[3], closeTo(95, 1e-6));
  });

  test('unrotatedFrameOf solves the upright frame of the bounding box',
      () {
    expect(unrotatedFrameOf([0, 0, 100, 50], 0), [0, 0, 100, 50]);
    /* the quarter turns swap the sides, the corners stay centred */
    expect(unrotatedFrameOf([0, 0, 50, 100], 90), [-25, 25, 100, 50]);
    expect(unrotatedFrameOf([0, 0, 100, 50], 180), [0, 0, 100, 50]);
    /* the round trip of every other angle walks both ways */
    for (final r in [30, 60, 90, 120, 150, 210, 300]) {
      final m = PdfMarkModel(
          type: PdfMarkType.rect,
          page: 1,
          x: 10,
          y: 20,
          w: 100,
          h: 50,
          rotation: r);
      final u = unrotatedFrameOf(markAabb(m), r);
      expect(u[2], closeTo(100, 1e-4), reason: 'width at $r');
      expect(u[3], closeTo(50, 1e-4), reason: 'height at $r');
      expect(u[0] + u[2] / 2, closeTo(60, 1e-4), reason: 'cx at $r');
      expect(u[1] + u[3] / 2, closeTo(45, 1e-4), reason: 'cy at $r');
    }
    /* the 45 degree turns own one degree of freedom, the square
       takes the place of the lost pair */
    final m45 = const PdfMarkModel(
        type: PdfMarkType.rect,
        page: 1,
        x: 10,
        y: 20,
        w: 100,
        h: 50,
        rotation: 45);
    final u45 = unrotatedFrameOf(markAabb(m45), 45);
    expect(u45[2], closeTo(75, 0.01));
    expect(u45[3], closeTo(75, 0.01));
  });

  test('a turned frame answers the hit test of its ink', () {
    final m = const PdfMarkModel(
        type: PdfMarkType.rect,
        page: 1,
        x: 0,
        y: 0,
        w: 100,
        h: 50,
        rotation: 45);
    /* the centre always answers */
    expect(m.hits(50, 25), isTrue);
    /* the low right corner of the bounding box sits outside the
       turned frame, the tap never picks the empty corner */
    expect(m.hits(95, 70), isFalse);
    /* a point of the turned frame answers wherever it sits */
    expect(m.hits(95, 45), isTrue);
  });

  test('only the framed kinds rotate', () {
    expect(markRotatable(PdfMarkType.rect), isTrue);
    expect(markRotatable(PdfMarkType.ellipse), isTrue);
    expect(markRotatable(PdfMarkType.stamp), isTrue);
    expect(markRotatable(PdfMarkType.typewriter), isTrue);
    expect(markRotatable(PdfMarkType.line), isFalse);
    expect(markRotatable(PdfMarkType.arrow), isFalse);
    expect(markRotatable(PdfMarkType.freehand), isFalse);
    expect(markRotatable(PdfMarkType.polygon), isFalse);
    expect(markRotatable(PdfMarkType.highlight), isFalse);
    expect(markRotatable(PdfMarkType.redact), isFalse);
  });

  test('the store rotates, undoes and keeps the angle through the edits',
      () {
    final store = MarksStore(author: 'Test');
    store.add(const PdfMarkModel(
        type: PdfMarkType.rect,
        page: 1,
        x: 10,
        y: 20,
        w: 100,
        h: 50));
    store.beginGesture();
    expect(store.rotateSelected(405), isTrue);
    store.endGesture();
    expect(store.marks.single.rotation, 45);
    expect(store.opsCount, 2);
    /* the same angle lands nothing */
    store.beginGesture();
    expect(store.rotateSelected(45), isFalse);
    store.endGesture();
    expect(store.opsCount, 2);
    /* the undo walks the angle back, the redo walks it again */
    expect(store.undo(), isTrue);
    expect(store.marks.single.rotation, 0);
    expect(store.redo(), isTrue);
    expect(store.marks.single.rotation, 45);
    /* the resize, the move and the text edit keep the angle */
    store.beginGesture();
    store.resizeSelected(5, 8, 30, 40, const []);
    store.endGesture();
    expect(store.marks.single.rotation, 45);
    expect(store.marks.single.x, 5);
    store.moveSelected(1, 2);
    expect(store.marks.single.rotation, 45);
    expect(store.marks.single.y, closeTo(10, 1e-9));
    /* the turn of the page carries the angle along */
    store.rotatePageDisplay(1, 90, 30, 40);
    expect(store.marks.single.rotation, 45);
  });

  test('annotFromMark answers the axis aligned /Rect of the corners',
      () {
    final m = const PdfMarkModel(
        type: PdfMarkType.rect,
        page: 1,
        x: 10,
        y: 20,
        w: 100,
        h: 50,
        rotation: 90);
    final a = annotFromMark(m, pageW: 200, pageH: 100);
    expect(a.rotation, 90);
    expect(a.rect[0], closeTo(35, 1e-6));
    expect(a.rect[1], closeTo(5, 1e-6));
    expect(a.rect[2], closeTo(85, 1e-6));
    expect(a.rect[3], closeTo(105, 1e-6));
    /* the kinds without a frame never carry an angle */
    final line = const PdfMarkModel(
        type: PdfMarkType.line,
        page: 1,
        x: 10,
        y: 20,
        w: 100,
        h: 50,
        points: const [10, 20, 110, 70],
        rotation: 90);
    expect(annotFromMark(line, pageW: 200, pageH: 100).rotation, 0);
  });

  test('annotObjectToPdf writes /Rotation only when it turns', () {
    final turned = annotFromMark(
        const PdfMarkModel(
            type: PdfMarkType.rect,
            page: 1,
            x: 10,
            y: 20,
            w: 100,
            h: 50,
            rotation: 90),
        pageW: 200,
        pageH: 100);
    final pdf = annotObjectToPdf(turned, pageNum: 3, apNum: 7);
    expect(pdf.contains(' /Rotation 90'), isTrue);
    final plain = annotFromMark(
        const PdfMarkModel(
            type: PdfMarkType.rect, page: 1, x: 10, y: 20, w: 100, h: 50),
        pageW: 200,
        pageH: 100);
    final pdf0 = annotObjectToPdf(plain, pageNum: 3, apNum: 7);
    expect(pdf0.contains('/Rotation'), isFalse);
  });

  test('buildAppearanceObject bakes the quarter turn with clean integers',
      () {
    final a = annotFromMark(
        const PdfMarkModel(
            type: PdfMarkType.rect,
            page: 1,
            x: 10,
            y: 20,
            w: 100,
            h: 50,
            rotation: 90),
        pageW: 200,
        pageH: 100);
    final ap = buildAppearanceObject(a);
    /* the BBox keeps the axis aligned /Rect */
    expect(ap.contains('/BBox [ 35 5 85 105 ]'), isTrue);
    /* the cm turns the upright frame around the centre: the
       quarter turn answers the plain integers, never a 0.0000
       nor a minus zero */
    expect(ap.contains('q 0 -1 1 0 5 115 cm'), isTrue);
    /* the body draws the upright frame: the writer interpolates
       its doubles raw, the tail of 10.0 never broke a reader */
    expect(ap.contains('10.0 30.0 100.0 50.0 re S'), isTrue);
    expect(ap.contains('0.0000'), isFalse);
    expect(ap.contains('-0'), isFalse);
  });

  test('buildAppearanceObject keeps the plain objects of before', () {
    final plain = buildAppearanceObject(const PdfAnnot(
        subtype: PdfAnnotSubtype.square, page: 1, rect: [10, 72, 110, 122]));
    expect(plain.contains(' cm '), isFalse);
    expect(plain.contains('/BBox [ 10 72 110 122 ]'), isTrue);
  });

  test('bakedRotationMatrix cuts its floats at six decimals', () {
    expect(bakedRotationMatrix(90, 60, 55), [0, -1, 1, 0, 5, 115]);
    expect(bakedRotationMatrix(0, 12.5, 7.25), [1, 0, 0, 1, 0, 0]);
    expect(bakedRotationMatrix(180, 12.5, 7.25), [-1, 0, 0, -1, 25, 14.5]);
    expect(bakedRotationMatrix(270, 60, 55), [0, 1, -1, 0, 115, -5]);
    /* the other angles keep four decimals at most */
    final m = bakedRotationMatrix(30, 60, 55);
    expect(m[0], closeTo(0.866025, 1e-6));
    expect(m[1], closeTo(-0.5, 1e-6));
  });

  test('markFromAnnot walks the angle and the frame back', () {
    final m = const PdfMarkModel(
        type: PdfMarkType.rect,
        page: 1,
        x: 10,
        y: 20,
        w: 100,
        h: 50,
        rotation: 30);
    final a = annotFromMark(m, pageW: 200, pageH: 100);
    final back = markFromAnnot(a, pageH: 100);
    expect(back!.rotation, 30);
    expect(back.x, closeTo(10, 1e-4));
    expect(back.y, closeTo(20, 1e-4));
    expect(back.w, closeTo(100, 1e-4));
    expect(back.h, closeTo(50, 1e-4));
    /* the /Rotation of the wild writers reads back ( the
       fractionary values round at annotFromParsedDict, covered
       below ) */
    const foxit = PdfAnnot(
        subtype: PdfAnnotSubtype.square,
        page: 1,
        rect: [10, 10, 110, 60],
        rotation: 309);
    final fm = markFromAnnot(foxit, pageH: 100);
    expect(fm!.rotation, 309);
    /* an angle of a kind without a frame never lands */
    const ink = PdfAnnot(
        subtype: PdfAnnotSubtype.ink,
        page: 1,
        rect: [10, 10, 110, 60],
        rotation: 45,
        inkList: [
          [10, 10, 110, 60]
        ]);
    expect(markFromAnnot(ink, pageH: 100)!.rotation, 0);
  });

  test('the quarter turn of the page composes with the angle', () {
    final m = const PdfMarkModel(
        type: PdfMarkType.rect,
        page: 1,
        x: 10,
        y: 20,
        w: 100,
        h: 50,
        rotation: 30);
    /* the angle of the handle rides as is through the
       quarter turn of the page */
    final a = annotFromMark(m, pageW: 200, pageH: 100, rotate: 90);
    expect(a.rotation, 30);
    final back =
        markFromAnnot(a, pageH: 100, pageW: 200, rotate: 90);
    expect(back!.rotation, 30);
  });

  test('the map of the annotation carries the angle', () {
    const a = PdfAnnot(
        subtype: PdfAnnotSubtype.square,
        page: 1,
        rect: [10, 10, 50, 40],
        rotation: 45);
    expect(PdfAnnot.fromMap(a.toMap())!.rotation, 45);
    const plain = PdfAnnot(
        subtype: PdfAnnotSubtype.square, page: 1, rect: [10, 10, 50, 40]);
    expect(PdfAnnot.fromMap(plain.toMap())!.rotation, 0);
  });

  test('annotFromParsedDict reads the three conventions of the editors',
      () {
    /* our own save and Foxit: /Rotation */
    final ours = annotFromParsedDict(
        {'Subtype': 'Square', 'Rect': [10, 10, 50, 40], 'Rotation': 45},
        page: 1);
    expect(ours!.rotation, 45);
    /* Adobe stamps /Rotate on its squares */
    final adobe = annotFromParsedDict(
        {'Subtype': 'Square', 'Rect': [10, 10, 50, 40], 'Rotate': 90},
        page: 1);
    expect(adobe!.rotation, 90);
    /* PXC carries fractionary values, the degree rounds */
    final pxc = annotFromParsedDict({
      'Subtype': 'Square',
      'Rect': [10, 10, 50, 40],
      'Rotation': -51.255196
    }, page: 1);
    expect(pxc!.rotation, 309);
    /* /Rotation wins when both sit in the dictionary */
    final both = annotFromParsedDict({
      'Subtype': 'Square',
      'Rect': [10, 10, 50, 40],
      'Rotation': 45,
      'Rotate': 90
    }, page: 1);
    expect(both!.rotation, 45);
    /* without any key the angle stays flat */
    final none = annotFromParsedDict(
        {'Subtype': 'Square', 'Rect': [10, 10, 50, 40]},
        page: 1);
    expect(none!.rotation, 0);
  });

  test('the typewriter keeps its padded box through the turn', () {
    final tw = const PdfMarkModel(
        type: PdfMarkType.typewriter,
        page: 1,
        x: 10,
        y: 20,
        w: 100,
        h: 28,
        text: 'hello',
        rotation: 90);
    final a = annotFromMark(tw, pageW: 200, pageH: 100);
    expect(a.rotation, 90);
    /* the padded box ( w >= 40, h >= the leading of the font )
       turns the same way, the AABB answers the /Rect */
    expect(a.rect[0], closeTo(46, 1e-4));
    expect(a.rect[1], closeTo(16, 1e-4));
    expect(a.rect[2], closeTo(74, 1e-4));
    expect(a.rect[3], closeTo(116, 1e-4));
  });
}
