/* Barrel of the network gate module ( lot 195 ): the single door
   every HTTP call of the app walks through. The layers: domain ( the
   pure policy, tested ), application ( the gate ), infrastructure (
   the direct transport and the confined net worker ).
   SPDX-License-Identifier: MIT. */
export 'application/net_gate.dart';
export 'domain/net_policy.dart';
export 'infrastructure/net_worker_main.dart' show runNetWorker;
export 'infrastructure/providers.dart' show netGate, netTransport;
