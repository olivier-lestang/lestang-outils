# Lot 620 remote backup (WIP)

This branch is a safety backup only. It is not a pull request and it does not contain a complete lot 620.

Included in this backup folder:
- commit_lot_620.ps1: the validation-first commit and push script.
- LOT-620-GIT.bat: the launcher for that script.

Not included:
- The native/pdf_ocr/pdf_ocr_layout source files, which remain in the Windows working tree.
- assets/ocr/ppdoclayout_s.onnx and assets/ocr/ppdoclayout_s.yml.
- The walked CI and test files.
- Flutter, MSVC, or native smoke validation results.

Remote main at the time of this backup: 1cd5c2d67d6c82de1521a38ceba4c365484e25e9 (lots 531/532 and the miniz hardening).
The Windows working tree contains the lot 620 changes on top of this main.

Binary upload limitation verified on this branch: a four-byte probe was stored as five UTF-8 bytes. Do not substitute base64 or Unicode text for the ONNX binary.
The Windows working tree must be synchronized before creating the real review branch and pull request.

Script SHA-256:
- commit_lot_620.ps1: bf4ae2a06a84055be4cee3182ccc79eb08de30bc722082c3775ac5a614d3d990
- LOT-620-GIT.bat: 5aaba0822dc2d939a4cf7bc3aa484be27498c6013bf257e63f304eb88d51c20c
