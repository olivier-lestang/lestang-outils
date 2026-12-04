/* The use case of the default PDF viewer feature ( lot 185 ): two
   reads in the registry of the user answer the verdict. The
   extension must point at the ProgId of the app and the open
   command of the ProgId must launch this very exe.
   SPDX-License-Identifier: MIT. */
import '../domain/pdf_association.dart';
import 'ports.dart';

class CheckPdfDefaultUseCase {
  const CheckPdfDefaultUseCase(this._registry);

  final RegistryReader _registry;

  Future<PdfDefaultState> call(String exe) async {
    final progId = await _registry.readDefaultValue(kPdfExtensionKey);
    if (progId == null || progId.isEmpty) return PdfDefaultState.unknown;
    if (progId != kPdfProgId) return PdfDefaultState.notDefault;
    final cmd = await _registry.readDefaultValue(kPdfOpenCommandKey);
    if (cmd == null || cmd.isEmpty) return PdfDefaultState.notDefault;
    return commandMatches(cmd, exe)
        ? PdfDefaultState.isDefault
        : PdfDefaultState.notDefault;
  }
}
