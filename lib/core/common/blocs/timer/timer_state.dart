part of 'timer_bloc.dart';

sealed class TimerState extends Equatable {
  const TimerState(this.duration);
  final int duration;

  @override
  List<Object> get props => [duration];
}

class TimerInitialState extends TimerState {
  const TimerInitialState(super.duration);
}

class TimerRunningState extends TimerState {
  const TimerRunningState(super.duration);
}

final class TimerRunComplete extends TimerState {
  const TimerRunComplete() : super(0);
}
