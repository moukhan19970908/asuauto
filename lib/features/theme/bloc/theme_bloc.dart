import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'theme_event.dart';
import 'theme_state.dart';

class ThemeBloc extends Bloc<ThemeEvent, ThemeState> {
  static const _key = 'isDark';

  ThemeBloc() : super(const ThemeState()) {
    on<ToggleTheme>(_onToggle);
    on<SetTheme>(_onSet);
    _loadSaved();
  }

  Future<void> _loadSaved() async {
    final prefs = await SharedPreferences.getInstance();
    final isDark = prefs.getBool(_key) ?? false;
    add(SetTheme(isDark));
  }

  Future<void> _onToggle(ToggleTheme event, Emitter<ThemeState> emit) async {
    final newMode = state.isDark ? ThemeMode.light : ThemeMode.dark;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key, newMode == ThemeMode.dark);
    emit(state.copyWith(themeMode: newMode));
  }

  void _onSet(SetTheme event, Emitter<ThemeState> emit) {
    emit(state.copyWith(
      themeMode: event.isDark ? ThemeMode.dark : ThemeMode.light,
    ));
  }
}
