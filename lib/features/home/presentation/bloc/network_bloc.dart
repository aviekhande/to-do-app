// lib/presentation/bloc/network_bloc.dart
//
// Monitors device connectivity and triggers SyncService on reconnect.
// Uses connectivity_plus stream.

import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:todo_offline_first/core/logger/app_logger.dart';
import 'package:todo_offline_first/core/network/network_info.dart';
import 'package:todo_offline_first/features/home/data/queue/sync_service.dart';

// ── Events ────────────────────────────────────────────────────────────────────

abstract class NetworkEvent extends Equatable {
  const NetworkEvent();
  @override
  List<Object?> get props => [];
}

class StartNetworkObservation extends NetworkEvent {}

class _NetworkStatusChanged extends NetworkEvent {
  final bool isConnected;
  const _NetworkStatusChanged(this.isConnected);
  @override
  List<Object?> get props => [isConnected];
}

// ── States ────────────────────────────────────────────────────────────────────

abstract class NetworkState extends Equatable {
  const NetworkState();
  @override
  List<Object?> get props => [];
}

class NetworkUnknown extends NetworkState {}
class NetworkConnected extends NetworkState {}
class NetworkDisconnected extends NetworkState {}

// ── Bloc ──────────────────────────────────────────────────────────────────────

class NetworkBloc extends Bloc<NetworkEvent, NetworkState> {
  final NetworkInfo _networkInfo;
  final SyncService _syncService;

  StreamSubscription<bool>? _subscription;

  NetworkBloc({
    required NetworkInfo networkInfo,
    required SyncService syncService,
  })  : _networkInfo = networkInfo,
        _syncService = syncService,
        super(NetworkUnknown()) {
    on<StartNetworkObservation>(_onStart);
    on<_NetworkStatusChanged>(_onStatusChanged);
  }

  Future<void> _onStart(
    StartNetworkObservation event,
    Emitter<NetworkState> emit,
  ) async {
    // Check current state first
    final isConnected = await _networkInfo.isConnected;
    emit(isConnected ? NetworkConnected() : NetworkDisconnected());

    // Subscribe to changes
    _subscription ??= _networkInfo.onConnectivityChanged.listen((connected) {
      add(_NetworkStatusChanged(connected));
    });
  }

  Future<void> _onStatusChanged(
    _NetworkStatusChanged event,
    Emitter<NetworkState> emit,
  ) async {
    if (event.isConnected) {
      AppLogger.i('[NETWORK] Connected — triggering queue sync');
      emit(NetworkConnected());
      // Network reconnect → flush the offline write queue
      _syncService.processPendingQueue().ignore();
    } else {
      AppLogger.i('[NETWORK] Disconnected — writes will queue locally');
      emit(NetworkDisconnected());
    }
  }

  @override
  Future<void> close() {
    _subscription?.cancel();
    return super.close();
  }
}
