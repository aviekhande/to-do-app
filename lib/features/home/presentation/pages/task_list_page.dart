// lib/presentation/pages/task_list_page.dart
//
// The main screen. Wires TaskBloc + NetworkBloc and shows the task list.

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:todo_offline_first/features/home/presentation/bloc/task_bloc.dart';
import 'package:todo_offline_first/features/home/presentation/widgets/add_task_dialog.dart';
import 'package:todo_offline_first/features/home/presentation/widgets/sync_status_banner.dart';
import 'package:todo_offline_first/features/home/presentation/widgets/task_card.dart';

import '../bloc/task_event.dart';
import '../bloc/task_state.dart';

class TaskListPage extends StatelessWidget {
  const TaskListPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const _TaskListView();
  }
}

class _TaskListView extends StatelessWidget {
  const _TaskListView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D1117),
      appBar: _buildAppBar(context),
      body: Column(
        children: [
          const SyncStatusBanner(),
          Expanded(child: _buildBody()),
        ],
      ),
      floatingActionButton: _buildFab(context),
    );
  }

  AppBar _buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: const Color(0xFF0D1117),
      elevation: 0,
      title: const Text(
        'My Tasks',
        style: TextStyle(
          color: Colors.white,
          fontSize: 24,
          fontWeight: FontWeight.bold,
        ),
      ),
      actions: [
        // Metrics button
        IconButton(
          icon: const Icon(Icons.bar_chart, color: Color(0xFF607BFF)),
          tooltip: 'Sync metrics',
          onPressed: () => _showMetrics(context),
        ),
        // Manual refresh
        IconButton(
          icon: const Icon(Icons.refresh, color: Color(0xFF607BFF)),
          tooltip: 'Refresh from cloud',
          onPressed: () => context.read<TaskBloc>().add(const LoadTasksEvent()),
        ),
      ],
    );
  }

  Widget _buildBody() {
    return BlocBuilder<TaskBloc, TaskState>(
      builder: (context, state) {
        if (state is TaskInitial) {
          return const Center(
            child: CircularProgressIndicator(color: Color(0xFF607BFF)),
          );
        }

        if (state is TaskError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Error: ${state.message}',
                style: const TextStyle(color: Color(0xFFE74C3C)),
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        if (state is TaskLoaded) {
          return _TaskList(state: state);
        }

        return const SizedBox.shrink();
      },
    );
  }

  Widget _buildFab(BuildContext context) {
    return FloatingActionButton(
      onPressed: () => _openAddDialog(context),
      backgroundColor: const Color(0xFF607BFF),
      child: const Icon(Icons.add, color: Colors.white),
    );
  }

  void _openAddDialog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF0D1117),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => BlocProvider.value(
        value: context.read<TaskBloc>(),
        child: const AddTaskDialog(),
      ),
    );
  }

  void _showMetrics(BuildContext context) {
    final taskBloc = context.read<TaskBloc>();
    showDialog(
      context: context,
      builder: (_) => BlocProvider.value(
        value: taskBloc,
        child: const _MetricsDialog(),
      ),
    );
  }
}

class _TaskList extends StatelessWidget {
  final TaskLoaded state;
  const _TaskList({required this.state});

  @override
  Widget build(BuildContext context) {
    final tasks = state.tasks;

    return RefreshIndicator(
      color: const Color(0xFF607BFF),
      onRefresh: () async {
        context.read<TaskBloc>().add(const LoadTasksEvent());
      },
      child: CustomScrollView(
        slivers: [
          // Loading indicator
          if (state.isSyncing)
            const SliverToBoxAdapter(
              child: LinearProgressIndicator(
                color: Color(0xFF607BFF),
                backgroundColor: Color(0xFF181C22),
              ),
            ),

          // Error message
          if (state.errorMessage != null)
            SliverToBoxAdapter(
              child: Container(
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFE74C3C).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  state.errorMessage!,
                  style:
                      const TextStyle(color: Color(0xFFE74C3C), fontSize: 12),
                ),
              ),
            ),

          // Stats row
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  _StatChip(
                    label: '${tasks.length} tasks',
                    color: const Color(0xFF607BFF),
                  ),
                  const SizedBox(width: 8),
                  _StatChip(
                    label: '${tasks.where((t) => t.isCompleted).length} done',
                    color: const Color(0xFF59C38E),
                  ),
                  const SizedBox(width: 8),
                  _StatChip(
                    label:
                        '${tasks.where((t) => !t.isCompleted).length} pending',
                    color: const Color(0xFFE57373),
                  ),
                ],
              ),
            ),
          ),

          // Empty state
          if (tasks.isEmpty)
            const SliverFillRemaining(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.check_circle_outline,
                      size: 64,
                      color: Color(0xFF2E3237),
                    ),
                    SizedBox(height: 16),
                    Text(
                      'No tasks yet',
                      style: TextStyle(color: Color(0xFF7B7D80), fontSize: 16),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Tap + to add your first task',
                      style: TextStyle(color: Color(0xFF44474C), fontSize: 13),
                    ),
                  ],
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.all(16),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final task = tasks[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: TaskCard(key: ValueKey(task.id), task: task),
                    );
                  },
                  childCount: tasks.length,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  final Color color;

  const _StatChip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style:
            TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _MetricsDialog extends StatelessWidget {
  const _MetricsDialog();

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF181C22),
      title: const Text('Sync Metrics', style: TextStyle(color: Colors.white)),
      content: BlocBuilder<TaskBloc, TaskState>(
        builder: (context, state) {
          int pending = 0;
          if (state is TaskLoaded) {
            pending = state.tasks.where((t) => !t.isSynced).length;
          }
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _MetricRow('Pending Sync', '$pending', const Color(0xFFE57373)),
            ],
          );
        },
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child:
              const Text('Close', style: TextStyle(color: Color(0xFF607BFF))),
        ),
      ],
    );
  }
}

class _MetricRow extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MetricRow(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Color(0xFF7B7D80))),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
        ],
      ),
    );
  }
}
