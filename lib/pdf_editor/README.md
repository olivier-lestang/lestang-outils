# lib/pdf_editor ( the PDF editor, the lots 155 to 524 )

The whole editor: a ribbon, document tabs, a side rail of
panels, a viewer of pdfium and the tools of the format. One
screen owns the state, the parts answer the panels, the model
owns the pure rules, the io layer owns the files.

## Layout

    lib/pdf_editor/
      screen.dart        the state fields, lifecycle and client startup
      screen_actions.dart  opening, commands and save actions
      screen_view.dart   exports, selection, search and document state
      screen_impl.dart   the concrete state, rendering and page widgets
      screen_io.dart     the platform side: open, extract, the file locks
      screen_ocr.dart    the OCR and the realign of the scans
      pdf_editor.dart    the barrel
      model/             the pure rules: marks, undo, permissions,
                         signatures, the save policy ( lot 524 )
      io/                draft files, temp files, export tasks, locks, logs
      ocr/               the OCR chain, its own README
      ui/                ribbon, doctabs, rail, viewer, dialogs, shell
      l10n/              the words of the editor

## The save policy ( lot 524 )

Every save asks one question first, and the rules with a
security incidence live in the native core
( `native/pdf_policy` ): the Dart twin of
`model/save_policy.dart` walks the same clauses when the symbols
are absent, and the words of the refusal answer the user.

```mermaid
flowchart TD
    A["save() or exportAnnotated()"] --> B["savePolicyOf: one call, the native table"]
    B --> C{"allowed ?"}
    C -- "no, /P or docMdp" --> D["snackbar: the clause of the permissions"]
    C -- "no, encrypted" --> E["the honest no dialog of the lot 355"]
    C -- "yes" --> F{"incremental ?"}
    F -- "yes" --> G["stampSaveInfoTask: append-only, the signature holds"]
    F -- "no" --> H["saveRewriteTask: the complete rewrite of the lot 348"]
    G --> I["write, the snackbar of the incremental save answers after"]
    H --> I
```

## The layers

- **model/** holds the pure state and rules: the marks store,
  the undo stacks, the pages, `pdf_permissions.dart` ( the /P
  bits and docMdp, `saveRefusalKeyOf` ), `signature_status.dart`
  ( `needsIncrementalSave`, `sigStatusOf` ), `save_policy.dart`
  ( the one question of every save ).
- **io/** owns the files: the session lock ( one shard per
  document ), the draft files, the export tasks, the journal.
- **ui/** owns the widgets only, no rule of the format lives
  there.
- **screen.dart** owns the state foundation. Three `part` files
  continue the same private library through a short abstract-class
  chain, ending in `_PdfEditorScreenStateImpl`; this keeps the
  `PdfEditorActions` contract and every field access type-safe while
  each module stays below 1000 lines. The IO and OCR extensions target
  the foundation, so they remain available to the whole chain. Heavy
  tasks ride `compute` isolates and the stamper of `lib/pdf_format`.


