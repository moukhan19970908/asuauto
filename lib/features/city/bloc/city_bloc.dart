import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/utils/cities.dart';
import 'city_event.dart';
import 'city_state.dart';

/// Город пользователя — один на всё приложение: пилюля в шапке, выбор при
/// регистрации и прайс услуг смотрят сюда же. Сохраняется между запусками.
class CityBloc extends Bloc<CityEvent, CityState> {
  static const _key = 'city_id';

  /// Ключ до сверки со справочником `/getCities`: в нём Жанаозен и Атырау
  /// лежали под id 3 и 4 наоборот.
  static const _legacyKey = 'cityId';

  CityBloc() : super(const CityState()) {
    on<CityChanged>(_onChanged);
    on<CityRestored>(_onRestored);
    _loadSaved();
  }

  Future<void> _loadSaved() async {
    final prefs = await SharedPreferences.getInstance();
    var saved = prefs.getInt(_key);
    if (saved == null) {
      final legacy = prefs.getInt(_legacyKey);
      if (legacy != null) {
        saved = switch (legacy) { 3 => 4, 4 => 3, _ => legacy };
        await prefs.setInt(_key, saved);
        await prefs.remove(_legacyKey);
      }
    }
    if (saved != null) add(CityRestored(saved));
  }

  Future<void> _onChanged(CityChanged event, Emitter<CityState> emit) async {
    // cityById отсекает id, которого нет в справочнике.
    final id = cityById(event.cityId).id;
    emit(state.copyWith(cityId: id));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_key, id);
  }

  void _onRestored(CityRestored event, Emitter<CityState> emit) {
    emit(state.copyWith(cityId: cityById(event.cityId).id));
  }
}
