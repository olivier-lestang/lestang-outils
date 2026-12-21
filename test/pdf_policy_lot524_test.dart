/* The tests of the native save policy ( lot 524 ): the pure twin
   pins the clauses of the lots 348, 355, 371 and 472, the
   contract walks the whole input space and proves the native
   core and the Dart twin answer the same table when the symbols
   resolve ( the CI hands PDFP_LIB, the machine of the user
   answers the twin and the loop stays green on both sides ), and
   the source pins keep the native table, the honest eols of the
   lot 524 and the wiring of the CI in one place.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:lestang_outils/pdf_editor/model/pdf_permissions.dart'
    show EditorPermissions;
import 'package:lestang_outils/pdf_editor/model/save_policy.dart'
    show savePolicyOf, savePolicyTwin;

/* The permissions of one scenario: the policy reads the docMdp and
   the two bits of /P it owns, the rest answers true. */
EditorPermissions _perm(
    {int docMdp = 0, bool canModify = true, bool canAnnotate = true}) {
  return EditorPermissions(
      canPrint: true,
      canModify: canModify,
      canCopy: true,
      canAnnotate: canAnnotate,
      canFillForms: true,
      canExtract: true,
      canAssemble: true,
      canHqPrint: true,
      owner: false,
      docMdp: docMdp);
}

void main() {
  test('a free document answers the complete rewrite', () {
    final a = savePolicyOf(
        perm: _perm(),
        sigStatus: 'none',
        certified: false,
        protected: false,
        contentChanged: true,
        marksChanged: true);
    expect(a.allowed, true);
    expect(a.incremental, false);
    expect(a.refusalKey, isNull);
    expect(a.protectedRefusal, false);
  });

  test('docMdp 1 refuses every change, annotations included', () {
    final a = savePolicyOf(
        perm: _perm(docMdp: 1),
        sigStatus: 'none',
        certified: false,
        protected: false,
        contentChanged: false,
        marksChanged: true);
    expect(a.allowed, false);
    expect(a.refusalKey, 'pdf-crypt-p-modify');
    expect(a.protectedRefusal, false);
  });

  test('the /P refuses the content it locks', () {
    final a = savePolicyOf(
        perm: _perm(canModify: false),
        sigStatus: 'none',
        certified: false,
        protected: false,
        contentChanged: true,
        marksChanged: false);
    expect(a.allowed, false);
    expect(a.refusalKey, 'pdf-crypt-p-modify');
  });

  test('the /P refuses the marks it locks', () {
    final a = savePolicyOf(
        perm: _perm(canAnnotate: false),
        sigStatus: 'none',
        certified: false,
        protected: false,
        contentChanged: false,
        marksChanged: true);
    expect(a.allowed, false);
    expect(a.refusalKey, 'pdf-crypt-p-annot');
  });

  test('docMdp 2 accepts the marks and refuses the content', () {
    final marks = savePolicyOf(
        perm: _perm(docMdp: 2, canModify: false, canAnnotate: true),
        sigStatus: 'none',
        certified: false,
        protected: false,
        contentChanged: false,
        marksChanged: true);
    expect(marks.allowed, true);
    expect(marks.incremental, false);
    final content = savePolicyOf(
        perm: _perm(docMdp: 2, canModify: false, canAnnotate: true),
        sigStatus: 'none',
        certified: false,
        protected: false,
        contentChanged: true,
        marksChanged: false);
    expect(content.allowed, false);
    expect(content.refusalKey, 'pdf-crypt-p-modify');
  });

  test('a protected file answers the honest no, changed or not', () {
    for (final changed in [false, true]) {
      final a = savePolicyOf(
          perm: _perm(),
          sigStatus: 'none',
          certified: false,
          protected: true,
          contentChanged: changed,
          marksChanged: false);
      expect(a.allowed, false);
      expect(a.protectedRefusal, true);
      expect(a.refusalKey, isNull);
    }
  });

  test('the permissions answer before the encryption', () {
    final a = savePolicyOf(
        perm: _perm(canModify: false),
        sigStatus: 'none',
        certified: false,
        protected: true,
        contentChanged: true,
        marksChanged: false);
    expect(a.allowed, false);
    expect(a.refusalKey, 'pdf-crypt-p-modify');
    expect(a.protectedRefusal, false);
  });

  test('a signed or certified file only accepts the incremental save', () {
    for (final sig in ['valid', 'partial']) {
      final a = savePolicyOf(
          perm: _perm(),
          sigStatus: sig,
          certified: false,
          protected: false,
          contentChanged: true,
          marksChanged: true);
      expect(a.allowed, true);
      expect(a.incremental, true);
    }
    final certifiedAnswer = savePolicyOf(
        perm: _perm(),
        sigStatus: 'none',
        certified: true,
        protected: false,
        contentChanged: true,
        marksChanged: true);
    expect(certifiedAnswer.allowed, true);
    expect(certifiedAnswer.incremental, true);
  });

  test('the contract walks the whole input space', () {
    /* savePolicyOf rides the native core when the symbols resolve
       ( the PDFP_LIB of the CI ) and the twin otherwise, the loop
       proves the two tables answer the same words on every
       input, so the fallback never changes a decision. */
    const sigWords = ['none', 'valid', 'partial'];
    var walked = 0;
    for (final sig in sigWords) {
      for (var certified = 0; certified < 2; certified++) {
        for (var protected = 0; protected < 2; protected++) {
          for (final docMdp in [0, 1, 2]) {
            for (var canModify = 0; canModify < 2; canModify++) {
              for (var canAnnotate = 0; canAnnotate < 2; canAnnotate++) {
                for (var content = 0; content < 2; content++) {
                  for (var marks = 0; marks < 2; marks++) {
                    final perm = _perm(
                        docMdp: docMdp,
                        canModify: canModify == 1,
                        canAnnotate: canAnnotate == 1);
                    final native = savePolicyOf(
                        perm: perm,
                        sigStatus: sig,
                        certified: certified == 1,
                        protected: protected == 1,
                        contentChanged: content == 1,
                        marksChanged: marks == 1);
                    final twin = savePolicyTwin(
                        perm: perm,
                        sigStatus: sig,
                        certified: certified == 1,
                        protected: protected == 1,
                        contentChanged: content == 1,
                        marksChanged: marks == 1);
                    expect(native.allowed, twin.allowed,
                        reason: 'allowed disagrees on sig=$sig docMdp='
                            '$docMdp content=$content marks=$marks');
                    expect(native.incremental, twin.incremental,
                        reason: 'incremental disagrees on sig=$sig');
                    expect(native.refusalKey, twin.refusalKey);
                    expect(native.protectedRefusal, twin.protectedRefusal);
                    walked++;
                  }
                }
              }
            }
          }
        }
      }
    }
    expect(walked, 576);
  });

  test('the sources pin the native table and the wiring', () {
    final gitattr = File('.gitattributes').readAsStringSync();
    expect(gitattr, contains('*.dart text eol=lf'));
    expect(gitattr, contains('lib/pdf_editor/screen_ocr.dart -text'));
    expect(gitattr, contains('assets/ocr/*.yml -text'));
    final header = File('native/pdf_policy/pdf_policy.h').readAsStringSync();
    expect(
        header,
        contains(
            'PDFP_EXPORT int pdfp_save_policy(int sigStatus, int certified,'));
    expect(header, contains('PDFP_REFUSED = -1'));
    final core = File('native/pdf_policy/pdf_policy.cpp').readAsStringSync();
    expect(core, contains('if (encrypted != 0) return PDFP_REASON_ENCRYPTED;'));
    expect(
        core, contains('if (sigStatus != PDFP_SIG_NONE || certified != 0)'));
    final dart = File('lib/pdf_editor/model/save_policy.dart').readAsStringSync();
    expect(dart,
        contains('typedef _PolicyD = int Function(int, int, int, int, int, int, int, int);'));
    final ci = File('.github/workflows/ci.yml').readAsStringSync();
    /* the lot 534 moved the paths to GITHUB_ENV, the export
       of a step died with the step */
    expect(ci, contains(r'"PDFP_LIB=$RUNNER_TEMP/libpdfp.so" >> "$GITHUB_ENV"'));
    expect(ci, contains('native/pdf_policy/pdf_policy_smoke.cpp'));
    final win = File('windows/runner/CMakeLists.txt').readAsStringSync();
    expect(win,
        contains(r'"${CMAKE_SOURCE_DIR}/../native/pdf_policy/pdf_policy.cpp"'));
    final linux = File('linux/runner/CMakeLists.txt').readAsStringSync();
    expect(linux,
        contains(r'"${CMAKE_SOURCE_DIR}/../native/pdf_policy/pdf_policy.cpp"'));
    final screen = File('lib/pdf_editor/screen.dart').readAsStringSync();
    expect(screen, contains('show savePolicyOf;'));
    expect(screen, contains('final incremental = policy.incremental;'));
  });
}
