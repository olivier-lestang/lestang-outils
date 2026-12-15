/* Lot 353: the refusal of an open answers its reason. A
   skeleton that carries its /Encrypt answers 'password',
   anything else answers 'broken': the parent asks its
   password dialog for a protected document alone, a file
   that resists its copy or its parse never wears the mask
   of a password.
   SPDX-License-Identifier: MIT. */
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/render_worker/pdf_worker_main.dart'
    show openRefusalReasonOf;

void main() {
  test('a skeleton with /Encrypt answers password', () {
    expect(openRefusalReasonOf('/Type /Catalog /Encrypt 5 0 R'),
        'password');
  });

  test('a plain skeleton answers broken', () {
    expect(openRefusalReasonOf('/Type /Catalog /Pages 2 0 R'),
        'broken');
  });

  test('a text that is no skeleton answers broken', () {
    expect(openRefusalReasonOf('not a pdf at all'), 'broken');
  });

  test('a certificate-locked handler answers certificate ( lot 373, 414 )', () {
    /* lot 414: 'locked' is the reason of a COPY the system refused, a
       certificate lock never wore that word twice: the dialog told the
       user the file was open in another program */
    expect(
        openRefusalReasonOf(
            '/Type /Catalog /Encrypt << /Filter /Adobe.PPKLite /V 5 /R 6 >>'),
        'certificate');
    expect(
        openRefusalReasonOf(
            '/Type /Catalog /Encrypt << /Filter /Adobe.PubSec /V 4 /R 4 >>'),
        'certificate');
    /* an unresolved /Encrypt reference keeps the password path */
    expect(openRefusalReasonOf('/Type /Catalog /Encrypt 5 0 R'), 'password');
  });
}
