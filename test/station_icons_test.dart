import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/database.dart'
    show NamedPoint, mergeStationPoints;
import 'package:lestang_outils/features/maps/station_icons.dart';

void main() {
  test('stationIconKey reads the line codes of the info field', () {
    expect(stationIconKey('m1', true), 'metro');
    // two lines of the same family own the transfer ring as well
    expect(stationIconKey('m1,m2', true), 'metro-transfer');
    expect(stationIconKey('m1,m2,m3', true), 'metro-transfer');
    expect(stationIconKey('rera', true), 'transilien');
    expect(stationIconKey('xren', true), 'tramway');
    expect(stationIconKey('wroum', true), 'metro');
    // a station served by two families gets the transfer variant too
    expect(stationIconKey('m1,rA', true), 'metro-transfer');
    expect(stationIconKey('t4,xren', true), 'transilien-transfer');
    // cable and funicular walk under the "others" button, no transfer
    expect(stationIconKey('c1', true), 'cable');
    expect(stationIconKey('f1', true), 'funicular');
    expect(stationIconKey('c1,f2', true), 'cable');
    // the dark theme appends -dark
    expect(stationIconKey('m1', false), 'metro-dark');
    expect(stationIconKey('m1,rA', false), 'metro-transfer-dark');
    // the code stops at the pipe (colour suffix), empty info = no icon
    expect(stationIconKey('m1|#FFBE00', true), 'metro');
    expect(stationIconKey('', true), isNull);
  });

  test('mergeStationPoints unions the codes of a doubled platform', () {
    /* Cenon Gare travels twice in the source of the base, once per
       line, a few ten-thousandths of a degree apart: one merged
       record, the icon and the bubble read the same codes */
    final pts = [
      NamedPoint('Cenon Gare', -0.5343 * 0.69, 44.8559, 'wbdxA,wbdxE'),
      NamedPoint('Cenon Gare', -0.5345 * 0.69, 44.8559, 'wbdxA'),
    ];
    final merged = mergeStationPoints(pts);
    expect(merged.length, 1);
    expect(merged.first.info, 'wbdxA,wbdxE');
    expect(merged.first.name, 'Cenon Gare');
    /* two platforms far apart keep their own records */
    final far = [
      NamedPoint('A', -0.5, 44.8559, 'wbdxA'),
      NamedPoint('B', -0.4, 44.8559, 'wbdxB'),
    ];
    expect(mergeStationPoints(far).length, 2);
    /* the transfer ring answers the merged codes */
    expect(stationIconKey(merged.first.info, true), 'tramway-transfer');
  });

  test('the icon list holds the 18 svg keys', () {
    const keys = <String>[
      'metro', 'metro-transfer', 'metro-dark', 'metro-transfer-dark',
      'transilien', 'transilien-transfer', 'transilien-dark', 'transilien-transfer-dark',
      'tramway', 'tramway-transfer', 'tramway-dark', 'tramway-transfer-dark',
      'cable', 'cable-dark',
      'funicular', 'funicular-dark',
      'lgv', 'lgv-dark',
    ];
    expect(kStationIconKeys.length, 18);
    for (final k in keys) {
      expect(kStationIconKeys.contains(k), isTrue, reason: k);
    }
    expect(lgvStationIconKey(true), 'lgv');
    expect(lgvStationIconKey(false), 'lgv-dark');
  });

  test('renderStationIconSvg reads circle, rect, a group and a path', () {
    const svg = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24">'
        '<title>test</title>'
        '<circle cx="12" cy="12" r="10" fill="#FFFFFF" stroke="#6F2DA8" stroke-width="3"/>'
        '<rect x="7" y="7.6" width="10" height="7.4" rx="1.7" fill="#1B5FA8"/>'
        '<g transform="translate(2.4 2.4) scale(0.8)">'
        '<path d="M7.7 15.8 V9.4 L12 12.8 L16.3 9.4 V15.8" fill="none"'
        ' stroke="#6F2DA8" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"/>'
        '</g>'
        '<path d="M6.2 8.7 H13.8 C16.1 8.7 18.4 10.3 19.2 12.4'
        ' C19.4 13.1 18.9 14.1 17.9 14.1 H6.2 Z" fill="#C2182F"/>'
        '</svg>';
    final ui.Picture p = renderStationIconSvg(svg);
    expect(p, isNotNull);
  });

  test('renderStationIconSvg rejects an unsupported path command', () {
    const svg = '<svg viewBox="0 0 24 24">'
        '<path d="M0 0 A1 1 0 0 1 2 2" fill="#FFFFFF"/></svg>';
    expect(() => renderStationIconSvg(svg), throwsArgumentError);
  });

  test('the 18 svg assets load and draw on a canvas', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await ensureStationIcons();
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    for (final key in kStationIconKeys) {
      expect(drawStationIcon(canvas, key, ui.Offset.zero, 8), isTrue, reason: key);
    }
    recorder.endRecording();
  });
}