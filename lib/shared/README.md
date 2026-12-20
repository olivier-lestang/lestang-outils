# lib/shared ( the shared widgets of the app )

The widgets and the helpers every tool shares: no rule of a
format, no codec, no file knowledge lives here, only the look
and the small pieces of the interface.

## Layout

    lib/shared/
      glass_card.dart, framed_card.dart   the cards of the tools
      palette.dart, palette_editor.dart   the colours and their editor
      dialogs/                            the shared dialogs ( the message,
                                          the buttons, the theme of lot 365 )
      fit_text.dart, pill.dart, dashed_border.dart, side_panel.dart,
      scroll_area.dart, search_bar.dart, floating_box.dart,
      visible_page.dart, mock_scrollbar.dart, mock_slider.dart,
      mock_spinner.dart, shortcut_tile.dart, panel_icons.dart,
      cards_icons.dart, palette_tools.dart   the small pieces

A new tool builds its screen on these pieces and keeps its own
logic in its own folder: the shared module stays free of the
domain, so the tools never import each other through it.

SPDX-License-Identifier: MIT
