import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'settings_service.dart';

enum AppPersona {
  basic,
  power,
  superUser,
}

class PersonaNotifier extends Notifier<AppPersona> {
  @override
  AppPersona build() {
    final index = SettingsService.getActivePersonaIndex();
    if (index >= 0 && index < AppPersona.values.length) {
      return AppPersona.values[index];
    }
    return AppPersona.basic;
  }

  void setPersona(AppPersona persona) {
    state = persona;
    SettingsService.setActivePersonaIndex(persona.index);
  }

  String get personaName {
    switch (state) {
      case AppPersona.basic:
        return 'BASIC';
      case AppPersona.power:
        return 'POWER';
      case AppPersona.superUser:
        return 'SUPER';
    }
  }

  String get description {
    switch (state) {
      case AppPersona.basic:
        return 'Standard backups with safe, automated defaults.';
      case AppPersona.power:
        return 'Enables shell visibility and custom backup options.';
      case AppPersona.superUser:
        return 'Full System Root access enabled. Proceed with caution.';
    }
  }
}

final personaProvider = NotifierProvider<PersonaNotifier, AppPersona>(() {
  return PersonaNotifier();
});
