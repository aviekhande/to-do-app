// lib/presentation/widgets/sync_status_banner.dart
//
// A small banner at the top of the task list that shows the
// current network state and sync progress.

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:todo_offline_first/features/home/presentation/bloc/network_bloc.dart';

class SyncStatusBanner extends StatelessWidget {
  const SyncStatusBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<NetworkBloc, NetworkState>(
      builder: (context, state) {
        if (state is NetworkConnected) {
          return const SizedBox.shrink();
        }

        if (state is NetworkDisconnected) {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
            color: const Color(0xFFE57373).withOpacity(0.15),
            child: const Row(
              children: [
                Icon(Icons.wifi_off, size: 16, color: Color(0xFFE57373)),
                SizedBox(width: 8),
                Text(
                  'Offline — changes will sync when connected',
                  style: TextStyle(
                    color: Color(0xFFE57373),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          );
        }

        return const SizedBox.shrink();
      },
    );
  }
}
