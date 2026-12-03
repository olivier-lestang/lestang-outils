/* The use case that schedules the boot check in the Run key of the
   current user ( lot 185 ): no admin password, HKCU alone.
   SPDX-License-Identifier: MIT. */
import '../domain/pdf_association.dart';
import 'ports.dart';

class BootCheckSchedule {
  const BootCheckSchedule(this._scheduler);

  final BootScheduler _scheduler;

  Future<bool> isEnabled() => _scheduler.isScheduled(kBootRunValue);

  Future<void> enable(String exe) =>
      _scheduler.schedule(kBootRunValue, bootRunCommand(exe));

  Future<void> disable() => _scheduler.unschedule(kBootRunValue);
}
