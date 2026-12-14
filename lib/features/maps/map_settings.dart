/* The per-map settings, like the dialogs of the web ( france-modale.js,
   carte-monde-reglages.js, ueConf of carte-union.js ): each group of
   layers and points switches on and off, the world map chooses its
   style ( ocean, night, ink, sketch ), its center ( Greenwich
   meridian, Americas, Oceania ) and its marked cities; everything
   persists at once in the preferences.
   SPDX-License-Identifier: MIT. */
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lestang_outils/core/app_scope.dart' show AppScope;
import 'package:lestang_outils/shared/floating_box.dart';
import 'package:lestang_outils/shared/search_bar.dart';
import 'package:lestang_outils/core/countries.dart' show countryName;
import 'package:lestang_outils/features/maps/world_map.dart' show disputedGroups;
import 'package:lestang_outils/features/maps/world_data.dart' show WorldCity;

/* a settings group: the title heads the dialog section ( a key of the
   glossary, the French text is the fallback ), the layers and points
   are the database keys it commands */
class CardGroup {
  final String title;
  final List<String> layers;
  final List<String> points;
  const CardGroup(this.title,
      {this.layers = const [], this.points = const []});
}

/* the groups of each map, those of the web dialogs; the order lines
   the chips of the legend up, one block per line ( the breaks of
   cardGroupBreaks below ) */
const cardGroups = <String, Map<String, CardGroup>>{
  'france': {
    'regions': CardGroup('grp-regions', layers: ['regions']),
    /* the contour of the country ( metropole and Corsica ) left the
       group of the departments ( lot 153 ): the outlines and the
       green tint of France follow the contour alone, a key outside
       every group stays lit, the map keeps its country even when
       every switch sleeps */
    'departments': CardGroup('grp-departments',
        layers: ['departments']),
    'cities': CardGroup('grp-cities',
        layers: ['municipalities'],
        points: ['big-cities', 'prefecture-seats', 'cities',
            'sub-prefectures']),
    'rivers': CardGroup('grp-rivers', layers: ['rivers']),
    'eez': CardGroup('grp-eez', layers: ['eez']),
    'motorways': CardGroup('grp-motorways', layers: ['motorways']),
    'national-roads': CardGroup('grp-national-roads', layers: ['national-roads']),
    'departmental-roads': CardGroup('grp-departmental-roads',
        layers: ['departmental-roads']),
    'lgv': CardGroup('grp-high-speed-lines',
        layers: ['lgv'], points: ['lgv-stations']),
    'transilien': CardGroup('grp-transilien',
        layers: ['paris', 'city-transports'],
        points: ['stations', 'paris-stations']),
    'metro': CardGroup('grp-metro',
        layers: ['paris', 'city-transports'],
        points: ['stations', 'paris-stations']),
    'tramway': CardGroup('grp-tramway',
        layers: ['paris', 'city-transports'],
        points: ['stations', 'paris-stations']),
    'others': CardGroup('grp-others',
        layers: ['paris', 'city-transports'],
        points: ['stations', 'paris-stations']),
  },
  'european-union': {
    /* the states at the three Natural Earth scales ( lot 176 ):
       one button per family, the painter of the card answers the
       bar of the map and draws the scale of the moment */
    'members': CardGroup('grp-members',
        layers: ['members-110m', 'members-50m', 'members-10m']),
    'others': CardGroup('grp-states',
        layers: ['others-110m', 'others-50m', 'others-10m']),
    /* the geometry of metropolitan France borrowed from the France
       card of the embedded base ( lot 169 ): the outlines of the
       regions and of the departments draw over the coarse member
       polygon, the towns wait for the zoom like on the France card */
    'regions': CardGroup('grp-regions', layers: ['regions']),
    'departments': CardGroup('grp-departments',
        layers: ['departments']),
    /* lot 295: one Cities button holds the outlines of the towns and
       their names, the two buttons of before melt into one; the
       lakes answer one button as well, its title tells the detailed
       level */
    'cities': CardGroup('grp-cities',
        layers: ['municipalities'], points: ['cities']),
    'capitals': CardGroup('grp-capitals', points: ['capitals']),
    'eez': CardGroup('grp-eez', layers: ['eez']),
    'rivers': CardGroup('grp-rivers',
        layers: ['rivers', 'main-rivers', 'fr-rivers']),
    'fine-lakes': CardGroup('grp-lakes-detailed',
        layers: ['lakes', 'fine-lakes']),
    /* the French networks join their neighbours ( lot 169 ): the
       autoroutes, the nationales and the departementales of France
       borrow the France card, the borrowed roads wait for the
       approach of the scale like the outlines of the towns */
    'motorways': CardGroup('grp-motorways', layers: ['fr-motorways']),
    'national-roads': CardGroup('grp-national-roads',
        layers: ['fr-national-roads']),
    'departmental-roads': CardGroup('grp-departmental-roads',
        layers: ['raw-neighbour-roads', 'fr-departmental-roads']),
    'lgv': CardGroup('grp-high-speed-lines',
        layers: ['lgv'], points: ['lgv-stations']),
    /* the metro of Paris on the Union card: the lines and the
       stations travel from the France card of the embedded base,
       the metro family alone answers the button, the bar of the
       scale gates them like on the France card */
    'metro': CardGroup('grp-metro',
        layers: ['paris', 'city-transports'],
        points: ['stations', 'paris-stations']),
  },
  'world': {
    'nuit': CardGroup('grp-night'),
    'soleil': CardGroup('grp-sun'),
    /* the position of the moon ( lot 160 ): its pale dot answers
       the yellow dot of the sun, the slider of the sun drives both
       bodies, it travels about thirteen degrees a day and the
       minute tick keeps up with the planet */
    'lune': CardGroup('grp-moon'),
    'grille': CardGroup('grp-grid'),
    'fuseaux': CardGroup('grp-timezones'),
    'equal-earth': CardGroup('grp-equal-earth'),
    'borders': CardGroup('grp-borders', layers: ['borders']),
    'cities': CardGroup('grp-cities', points: ['cities']),
    'horloges': CardGroup('grp-clocks'),
    /* the rivers and the high-speed lines of the world live in the
       base itself ( lot 153, monde/fleuves and monde/lgv ): the whole
       planet answers their buttons, the layers of the Union kept
       the rivers and the lines inside Europe alone */
    'rivers': CardGroup('grp-rivers', layers: ['rivers']),
    /* the lines and the station buildings travel together ( lot
       158 ) : one button, the buildings follow their lines */
    'lgv': CardGroup('grp-high-speed-lines',
        layers: ['lgv', 'lgv-stations']),
    'regles': CardGroup('grp-rulers'),
  },
};

/* the styles of the world map, those of WM_STYLES of the web; the
   labels are keys of the glossary */
const styleLabels = <String, String>{
  'ocean': 'style-ocean',
  'nuit': 'style-night',
  'encre': 'style-ink',
  'croquis': 'style-sketch',
};

/* the centers of the world map, those of the web dialog; a small class
   rather than a double-keyed map: Dart refuses doubles as keys of a
   const map; the titles are keys of the glossary */
class WorldCenter {
  final double value;
  final String title;
  const WorldCenter(this.value, this.title);
}

const worldCenters = <WorldCenter>[
  WorldCenter(0.0, 'centre-greenwich'),
  WorldCenter(-90.0, 'center-americas'),
  WorldCenter(150.0, 'center-oceania'),
];

/* the lines after which the chips of the legend go down a line: the
   states and the waters first, the roads then, the transports last */
const cardGroupBreaks = <String, Set<String>>{
  'france': {'eez', 'departmental-roads'},
  'european-union': {'regions', 'motorways', 'lgv'},
  /* the world breaks before its cities: the styles and the border
     stay on the first line, the cities, their clocks, the rivers
     and the high-speed lines take the second one */
  'world': {'borders'},
};

/* the public transports of the cities wait for the approach of the
   scale: the lit buttons keep their word only when the bar of the
   map reads fifteen kilometres or less, the high-speed lines answer
   at every scale ( their keys stay out of the set ) */
const publicTransportKeys = <String>{
  'paris',
  'city-transports',
  'stations',
  'paris-stations',
};
const kTransportScaleKm = 15.0;

/* the persistent name of a city reads the bar too: one kilometre or
   less, the labels would crowd the whole country at rest, the bubble
   of the pointer tells the name elsewhere */
const kCityLabelScaleKm = 1.0;

/* does the key of a layer or of a point group belong to a lit group?
   a key outside every group stays visible */
bool groupVisible(String map, String key, Map<String, bool> groups) {
  /* the four transport groups of the France card share the same
     layers: a key owned by several groups stays lit while one of
     its groups burns, the single-owner keys of the other maps keep
     their former answer */
  var seen = false;
  for (final e
      in (cardGroups[map] ?? const <String, CardGroup>{}).entries) {
    if (e.value.layers.contains(key) || e.value.points.contains(key)) {
      seen = true;
      if (groups[e.key] ?? true) return true;
    }
  }
  return !seen;
}

/* the transport family of a line code of the France card: the Paris
   metro ( m1 m14, the m3b m7b branches ), the RER and the Transilien
   lines ( r* t* ), the trams of Paris and of the cities ( x*, w*,
   xrouM stays a metro ), the cables and funiculars walk with the
   others */
String transportGroupOf(String code) {
  final c = code.toLowerCase();
  if (c.startsWith('m')) return 'metro';
  if (c.startsWith('x')) return c == 'xren' ? 'tramway' : 'metro';
  if (c.startsWith('w')) return c == 'wroum' ? 'metro' : 'tramway';
  if (c.startsWith('c')) return 'others';
  if (c.startsWith('r') || c.startsWith('t')) return 'transilien';
  return 'others';
}

/* the persisted visibilities of a map: one boolean per group, all lit
   by default */
Future<Map<String, bool>> readVisibility(String map) async {
  final p = await SharedPreferences.getInstance();
  final m = <String, bool>{};
  for (final g in (cardGroups[map] ?? const <String, CardGroup>{}).keys) {
    m[g] = p.getBool('visibilite-$map-$g') ?? true;
  }
  /* the clocks stay off until they are lit: they take room under the
     time slider, the web opens its table on demand */
  if (map == 'world' && !p.containsKey('visibilite-world-clocks')) {
    m['horloges'] = false;
  }
  /* lot 295: the merged lakes group answers its button alone, the
     saved off value of the old fine-lakes button keeps its word */
  return m;
}

Future<void> writeVisibility(String map, String group, bool value) async {
  final p = await SharedPreferences.getInstance();
  await p.setBool('visibilite-$map-$group', value);
}

/* the style of the world map, ocean by default */
Future<String> readWorldStyle() async {
  final p = await SharedPreferences.getInstance();
  final s = p.getString('style-world') ?? 'ocean';
  return styleLabels.containsKey(s) ? s : 'ocean';
}

Future<void> writeWorldStyle(String style) async {
  final p = await SharedPreferences.getInstance();
  await p.setString('style-world', style);
}

/* the center of the world map, Greenwich meridian by default */
Future<double> readWorldCenter() async {
  final p = await SharedPreferences.getInstance();
  if (!p.containsKey('center-world')) return 0.0;
  final v = p.getDouble('center-world') ?? 0.0;
  return worldCenters.any((c) => c.value == v) ? v : 0.0;
}

Future<void> writeWorldCenter(double center) async {
  final p = await SharedPreferences.getInstance();
  await p.setDouble('center-world', center);
}

/* The Equal Earth projection follows the group switch of the dialog
   ( visibilite-monde-equal-earth ), like the sun, the graticule and
   the time zones: one single preference key per option. */

/* the choices of the contested borders menu: one key per conflict,
   an empty value stays neutral, everything persists as JSON */
Future<Map<String, String>> readDisputed() async {
  final p = await SharedPreferences.getInstance();
  final s = p.getString('conflicts-world');
  if (s == null || s.isEmpty) return <String, String>{};
  try {
    final decoded = jsonDecode(s);
    if (decoded is Map<String, dynamic>) {
      return decoded.map((k, v) => MapEntry(k, v.toString()));
    }
  } catch (_) {}
  return <String, String>{};
}

Future<void> writeDisputed(Map<String, String> conflicts) async {
  final p = await SharedPreferences.getInstance();
  await p.setString('conflicts-world', jsonEncode(conflicts));
}

/* the marked cities of the world map: only the hidden ones persist,
   all the others stay displayed */
Future<Set<String>> readHiddenCities() async {
  final p = await SharedPreferences.getInstance();
  return (p.getStringList('world-hidden-cities') ?? const <String>[]).toSet();
}

Future<void> writeHiddenCities(Set<String> hidden) async {
  final p = await SharedPreferences.getInstance();
  await p.setStringList(
      'world-hidden-cities', hidden.toList(growable: false)..sort());
}

/* the settings dialog of a map, like on the web: one switch per group
   of layers, the styles and the center of the world as radio buttons,
   the marked cities behind their own box; every change persists at
   once, the map redraws behind */
Future<void> mapSettingsDialog(
    BuildContext context,
    String map,
    Map<String, bool> groups,
    String worldStyle,
    double worldCenter,
    Map<String, String> conflicts, {
    void Function(String group, bool value)? onChanged,
    void Function(String style)? onStyleChanged,
    void Function(double center)? onCenterChanged,
    void Function(Map<String, String> conflicts)? onConflictsChanged,
    void Function()? onPickCities,
  }) async {
  var style = worldStyle;
  /* the labels follow the interface language through the root scope */
  final t = AppScope.of(context).translator;
  var center = worldCenter;
  var disputed = conflicts;
  await showFloatingBox<void>(
      context: context,
      builder: (context) => StatefulBuilder(
          builder: (context, setSheet) => SafeArea(
                child: ListView(shrinkWrap: true, children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
                    child: Text(t('settings-map'),
                        style: Theme.of(context).textTheme.titleMedium),
                  ),
                  for (final e
                      in (cardGroups[map] ?? const <String, CardGroup>{})
                          .entries)
                    SwitchListTile(
                      title: Text(t(e.value.title)),
                      value: groups[e.key] ?? true,
                      onChanged: (value) {
                        setSheet(() {});
                        onChanged?.call(e.key, value);
                      },
                    ),
                  if (map == 'world') ...[
                    const Divider(),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
                      child: Text(t('dlg-disputed')),
                    ),
                    ListTile(
                      leading: const Icon(Icons.public),
                      title: Text(t('dlg-disputed')),
                      subtitle: Text(t('dlg-choose-views')),
                      trailing: disputed.values.any((v) => v.isNotEmpty)
                          ? Badge(
                              label:
                                  Text('${disputed.values.where((v) => v.isNotEmpty).length}'),
                            )
                          : const Icon(Icons.chevron_right),
                      onTap: () async {
                        await disputedBordersDialog(context, disputed,
                            (updated) {
                          setSheet(() => disputed = updated);
                          onConflictsChanged?.call(updated);
                        });
                      },
                    ),
                    const Divider(),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
                      child: Text(t('dlg-appearance')),
                    ),
                    for (final s in styleLabels.keys)
                      RadioListTile<String>(
                        title: Text(t(styleLabels[s] ?? s)),
                        value: s,
                        groupValue: style,
                        onChanged: (value) {
                          if (value == null) return;
                          setSheet(() => style = value);
                          onStyleChanged?.call(value);
                        },
                      ),
                    const Divider(),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
                      child: Text(t('dlg-centering')),
                    ),
                    for (final c in worldCenters)
                      RadioListTile<double>(
                        title: Text(t(c.title)),
                        value: c.value,
                        groupValue: center,
                        onChanged: (value) {
                          if (value == null) return;
                          setSheet(() => center = value);
                          onCenterChanged?.call(value);
                        },
                      ),
                    ListTile(
                      leading: const Icon(Icons.location_city),
                      title: Text(t('dlg-marked-cities')),
                      subtitle: Text(t('dlg-choose-cities')),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: onPickCities,
                    ),
                  ],
                  const SizedBox(height: 12),
                ]),
              )));
}

/* the choices of the eight conflicts, like the unfolding menu of the
   web: a neutral radio ( dotted or ordinary border ) and one radio
   per view; an empty value stays neutral and no side is taken */
Future<void> disputedBordersDialog(
    BuildContext context,
    Map<String, String> conflicts,
    void Function(Map<String, String> updated) onChange) async {
  /* the labels follow the interface language through the root scope */
  final t = AppScope.of(context).translator;
  /* the neutral label and the value of each radio: the de facto
     situations read as such, the others as neutral; the labels are
     keys of the glossary */
  const neutralLabels = <String, String>{
    'chypre': 'neutral-cyprus',
    'golan': 'neutral-golan',
  };
  const views = <String, List<List<String>>>{
    'crimee': [
      ['ua', 'view-ukrainian'],
      ['ru', 'view-russian'],
    ],
    'kashmir': [
      ['in', 'view-indian'],
      ['pk', 'view-pakistani'],
    ],
    'taiwan': [
      ['cn', 'view-chinese'],
    ],
    'wsahara': [
      ['ma', 'view-moroccan'],
    ],
    'kosovo': [
      ['rs', 'view-serbian'],
    ],
    'chypre': [
      ['unie', 'united-island'],
    ],
    'golan': [
      ['syrien', 'attached-syria'],
    ],
    'essequibo': [
      ['ve', 'view-venezuelan'],
    ],
  };
  var current = conflicts;
  await showFloatingBox<void>(
      context: context,
      builder: (context) => StatefulBuilder(
          builder: (context, setSheet) => SafeArea(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
                    child: Text(t('dlg-disputed'),
                        style: Theme.of(context).textTheme.titleMedium),
                  ),
                  Flexible(
                      child: ListView(shrinkWrap: true, children: [
                    for (final e in disputedGroups.entries) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                        child: Text(t('conflict-${e.key}'),
                            style:
                                Theme.of(context).textTheme.titleSmall),
                      ),
                      RadioListTile<String>(
                        dense: true,
                        title: Text(t(neutralLabels[e.key] ?? 'neutral')),
                        value: '',
                        groupValue: current[e.key] ?? '',
                        onChanged: (value) {
                          setSheet(() {});
                          final updated = {...current};
                          updated[e.key] = value ?? '';
                          current = updated;
                          onChange(updated);
                        },
                      ),
                      for (final v in views[e.key] ?? const <List<String>>[])
                        RadioListTile<String>(
                          dense: true,
                          title: Text(t(v[1])),
                          value: v[0],
                          groupValue: current[e.key] ?? '',
                          onChanged: (value) {
                            setSheet(() {});
                            final updated = {...current};
                            updated[e.key] = value ?? '';
                            current = updated;
                            onChange(updated);
                          },
                        ),
                    ],
                  ])),
                ]),
              )));
}

/* The box of the marked cities of the world: a field filters the
   names, the cities stand grouped by country, the countries and the
   cities sort in the language of the interface, the country names
   translate by their code; show all and none at once, every change
   persists at once. */
Future<void> worldCitiesDialog(BuildContext context,
    List<WorldCity> cities, Set<String> hidden,
    void Function(Set<String> updated) onChange) async {
  /* the labels follow the interface language through the root scope */
  final t = AppScope.of(context).translator;
  /* the box owns its copy of the hidden set: the checkboxes used to
     read the set of the opening, every tick after the first rebuilt
     on a stale copy and the changes fought each other */
  var hiddenNow = <String>{...hidden};
  final q = TextEditingController();
  /* the cities grouped by country, every list sorted by name, the
     countries sorted by their translated name */
  final byCountry = <String, List<WorldCity>>{};
  for (final c in cities) {
    byCountry.putIfAbsent(c.cc, () => []).add(c);
  }
  String cname(String cc) =>
      countryName(cc, byCountry[cc]!.first.country, t.language);
  final countries = byCountry.keys.toList()
    ..sort((a, b) => cname(a).compareTo(cname(b)));
  for (final cc in countries) {
    byCountry[cc]!.sort((a, b) => a.name.compareTo(b.name));
  }
  try {
    await showFloatingBox<void>(
        context: context,
        builder: (context) => StatefulBuilder(
            builder: (context, setSheet) => SafeArea(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
                      child: Text(t('dlg-marked-cities'),
                          style: Theme.of(context).textTheme.titleMedium),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Text(
                          '${cities.length - hiddenNow.length} ${t('dlg-on')} ${cities.length}'),
                    ),
                    /* the filter reads the names of the cities and the
                       names of their countries, the shared glass bar
                       of the application keeps the quiet border inside
                       the sheet */
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: SearchBarTemplate(
                        controller: q,
                        glow: false,
                        hint: t('dlg-filter'),
                        onChanged: (_) => setSheet(() {}),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Row(children: [
                        TextButton(
                            onPressed: () {
                              hiddenNow = <String>{};
                              onChange(<String>{});
                              setSheet(() {});
                            },
                            child: Text(t('dlg-show-all'))),
                        TextButton(
                            onPressed: () {
                              hiddenNow = cities
                                  .map((v) => v.name)
                                  .toSet();
                              onChange({...hiddenNow});
                              setSheet(() {});
                            },
                            child: Text(t('dlg-none'))),
                      ]),
                    ),
                    /* the rows of the list: a country header then its
                       cities, only the filtered ones; the builder keeps
                       the box smooth, five hundred tiles never build at
                       once */
                    Flexible(
                        child: _cityRows(context, cities, countries,
                            byCountry, cname, q.text, hiddenNow, (checked, n) {
                          if (checked ?? true) {
                            hiddenNow.remove(n);
                          } else {
                            hiddenNow.add(n);
                          }
                          onChange({...hiddenNow});
                          setSheet(() {});
                        })),
                  ]),
                )));
  } finally {
    /* lot 388: the filter controller dies with the route, it never
       outlives the box */
    q.dispose();
  }
}

/* the virtualized rows of the cities: the header of every country
   then its cities, only the ones the filter keeps */
Widget _cityRows(
    BuildContext context,
    List<WorldCity> cities,
    List<String> countries,
    Map<String, List<WorldCity>> byCountry,
    String Function(String) cname,
    String query,
    Set<String> hiddenNow,
    void Function(bool? checked, String name) onToggle) {
  final needle = query.trim().toLowerCase();
  bool kept(WorldCity c, String country) =>
      needle.isEmpty ||
      c.name.toLowerCase().contains(needle) ||
      country.toLowerCase().contains(needle);
  final rows = <Object>[];
  for (final cc in countries) {
    final country = cname(cc);
    final kept2 = byCountry[cc]!
        .where((v) => kept(v, country))
        .toList(growable: false);
    if (kept2.isEmpty) continue;
    rows.add(country);
    rows.addAll(kept2);
  }
  return ListView.builder(
      itemCount: rows.length,
      itemBuilder: (context, i) {
        final row = rows[i];
        if (row is String) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 2),
            child: Text(row,
                style: Theme.of(context)
                    .textTheme
                    .titleSmall
                    ?.copyWith(fontWeight: FontWeight.w700)),
          );
        }
        final c = row as WorldCity;
        return CheckboxListTile(
          dense: true,
          value: !hiddenNow.contains(c.name),
          title: Text(c.name),
          onChanged: (checked) => onToggle(checked, c.name),
        );
      });
}