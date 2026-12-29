# Lot 620 remote backup (WIP)

This branch is a safety backup only. It is not a pull request and it does not contain a complete lot 620.

Included on this branch:
- temp/lot-620-backup/commit_lot_620.ps1 and temp/lot-620-backup/LOT-620-GIT.bat.
- The native layout sources at native/pdf_ocr/pdf_ocr_layout*.{h,cpp} and native/pdf_ocr/README.md.
- The ORT multi-input bridge and asset pins in lib/pdf_editor/ocr/.
- pubspec.yaml, .github/workflows/ci.yml, and the walked contract tests.
- The corrected root LOT-620-GIT.bat launcher.

Text source backup commits:
- 479b4d9bd3958c2a685d185f004b8fd7a167ef62: native layout sources and bridge.
- b45fe473c806c3253dd46195088ed8005b12a6b3: CI and main contract tests.
- 02f6eead25769fa047a709f50b15abce9c2965ca: family contract tests A.
- 9736faa989054ab44d7a5e50296264622c8a47e6: family contract tests B.
- 624308bfb36f6b659c301f6fbfead707c9ffc733: removed the stale LOT-618 status guard.
- 75697af84812593e194024e37c109aee3113d94a: fixed native smoke CMD quoting.

Not included:
- assets/ocr/ppdoclayout_s.onnx and assets/ocr/ppdoclayout_s.yml; both remain only in the Windows working tree.
- Flutter, MSVC, or native smoke validation results.

LOT-618-GIT.bat is already absent from main. No deletion of that launcher is pending in lot 620.

Remote main at the time of this backup: 1cd5c2d67d6c82de1521a38ceba4c365484e25e9 (lots 531/532 and the miniz hardening).
The Windows working tree contains the lot 620 changes on top of this main.

Binary upload limitation verified on this branch: a four-byte probe was stored as five UTF-8 bytes. Do not substitute base64 or Unicode text for the ONNX binary.
No lot-620-layout-analyse branch or pull request exists on GitHub. The Windows working tree must be validated before creating the real review branch and pull request.

Script SHA-256:
- commit_lot_620.ps1: 9ef8355ac79551da3ec3ad4555685227d63bfd8fa4276fe6bf8c4149f9976c68
- LOT-620-GIT.bat: 5aaba0822dc2d939a4cf7bc3aa484be27498c6013bf257e63f304eb88d51c20c
