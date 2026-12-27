part of 'main.dart';

/* Module: The tools side panel, its categories and its card icons.
   This part shares the application library so its private state and
   startup globals remain encapsulated. */

/* The side panel: the tools grouped in fixed categories, from the top
   of the window down, with a horizontal line between the groups. The
   buttons carry a 52 px touch target, the full name of the tool shows
   as a tooltip. */
class SidePanel extends StatelessWidget {
  const SidePanel(
      {super.key,
      required this.selected,
      required this.onSelect,
      required this.translator,
      required this.categoryOrder,
      required this.hiddenCategories,
      required this.onOpenEditor,
      this.wide = false});

  final int selected;
  final ValueChanged<int> onSelect;
  final Translator translator;
  final List<String> categoryOrder;
  final Set<String> hiddenCategories;
  /* lot 206vingtsixier: this callback raised the bordeaux button
     of the head of the panel ( the lot 206octier ), the button
     is gone with the ask of the run, the field stays wired so
     the door of the editor comes back with one line the day it
     is asked again */
  final VoidCallback onOpenEditor;
  /* the panel widens while the home screen shows ( lot 142 ) */
  final bool wide;

  Widget _sep() => const Divider(height: 1, indent: 16, endIndent: 12);

  /* lot 206vingtsixier: the dedicated button of the PDF editor (
     the lot 206octier ) is gone with the ask of the run: the
     panel keeps its categories alone, the editor stays reachable
     through the organiser card and through the pdf hand over of
     the system, the keys of the l10n stay for the organiser */
  @override
  Widget build(BuildContext context) {
    final light = Theme.of(context).brightness == Brightness.light;
    Widget button(int index, Widget icon, String labelKey, String tooltipKey) =>
        SideButtonTemplate(
          selected: selected == index,
          icon: icon,
          label: translator(labelKey),
          tooltip: translator(tooltipKey),
          onTap: () => onSelect(index),
        );
    /* the icon of one card of the registry */
    Widget iconOf(String key) => switch (key) {
          /* lot 171: the home button carries the logo of the
             application instead of the house of the first runs */
          'home' => SvgPicture.asset('assets/icon/app-icon.svg',
              height: 30, fit: BoxFit.contain),
          'pdf' => pdfIcon(),
          'pdf-pages' => const Icon(Icons.pages),
          'search' => const Icon(Icons.search),
          'image-convert' => const Icon(Icons.image),
          'settings' => settingsIcon(),
          'info' => infoIcon(),
          'licenses' => const Icon(Icons.copyright_outlined),
          _ => const SizedBox.shrink(),
        };
    /* the short name and the tooltip of one card: the label of the
       panel and the full name of the tool differ for many cards */
    (String, String) labelsOf(String key) => switch (key) {
          /* lot 171: the home button carries the logo alone, its
             label stays empty; the short names of the tools read on
             the court-* keys of the glossary */
          'home' => ('', 'home'),
          'pdf' => ('short-pdf', 'app-pdf'),
          'pdf-pages' => ('short-organizer', 'app-pdf-pages'),
          'settings' => ('parameters', 'parameters'),
          'info' => ('short-info', 'info'),
          'licenses' => ('licenses', 'app-licenses'),
          _ => (key, key),
        };
    /* lot 171: the layout of one category walks the template: the
       logo sits centred on its own row, the tools read Compres. de PDF
       then Organiseur on their two columns, the internet walks
       three by three */
    SideLayout layoutOf(String cat) => switch (cat) {
          'home' => SideLayout.one,
          'cat-tools' => SideLayout.two,
          _ => SideLayout.three,
        };

    /* the cards of one category, the membership of the registry */
    List<String> cardsOf(String cat) =>
        categoryCards[cat] ?? const <String>[];

    /* the visible categories in the order of the settings: a hidden
       one leaves the panel, a group without cards never shows, its
       buttons never leave the registry */
    final visible = categoryOrder
        .where((c) => !hiddenCategories.contains(c))
        .where((c) => cardsOf(c).isNotEmpty)
        .toList();
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeInOut,
      width: wide ? 320 : 232,
      decoration: BoxDecoration(
          gradient: light
              ? const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xffdbeafe), Color(0xffbfdbfe)])
              : const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xff0b1220), Color(0xff101c33)]),
          border: Border(
              right: BorderSide(
                  color: light ? const Color(0xff93c5fd) : Colors.white12))),
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            /* lot 206vingtsixier: the bordeaux editor button of
               the lot 206octier is gone from the head of the
               panel ( the ask of the run ), the editor stays
               reachable through the organiser card and through
               the pdf hand over of the system */
            /* one category per group of the panel ( lot 171 ): the
               template draws the header, then the rows of its cards
               in the layout of the category; a separator between
               the groups, the home group goes without its header */
            for (var g = 0; g < visible.length; g++) ...[
              if (g > 0) _sep(),
              SideGroupTemplate(
                title: translator(visible[g]),
                showTitle: visible[g] != 'home',
                layout: layoutOf(visible[g]),
                children: [
                  for (final key in cardsOf(visible[g]))
                    button(cardKeys.indexOf(key), iconOf(key),
                        labelsOf(key).$1, labelsOf(key).$2)
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
