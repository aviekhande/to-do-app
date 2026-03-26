part of 'timer_bloc.dart';

sealed class TimerEvent extends Equatable {
  const TimerEvent();

  @override
  List<Object> get props => [];
}

class StartTimerEvent extends TimerEvent {
  final int duration;
  const StartTimerEvent(this.duration);
}

class ResetTimerEvent extends TimerEvent {
  const ResetTimerEvent();
}

class TimerTickedEvent extends TimerEvent {
  final int duration;
  const TimerTickedEvent({required this.duration});
}
