import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/local/local_storage_service.dart';

class OnboardingNotifier extends Notifier<bool> {
  @override
  bool build() {
    return ref.read(localStorageServiceProvider).hasSeenOnboarding();
  }

  Future<void> completeOnboarding() async {
    state = true;
    await ref.read(localStorageServiceProvider).setOnboardingSeen(true);
  }
}

final onboardingSeenProvider = NotifierProvider<OnboardingNotifier, bool>(
  OnboardingNotifier.new,
);
