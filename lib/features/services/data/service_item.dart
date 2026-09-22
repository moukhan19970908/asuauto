import 'package:flutter/material.dart';

/// Группа услуг: задаёт иконку в списке, чтобы позицию было видно с одного
/// взгляда — масло, коробка, тормоза и так далее.
enum ServiceCategory {
  engineOil(Icons.oil_barrel),
  transmission(Icons.settings),
  coolant(Icons.thermostat),
  brakes(Icons.disc_full),
  filters(Icons.filter_alt),
  spark(Icons.bolt),
  climate(Icons.ac_unit),
  grease(Icons.water_drop),
  diagnostics(Icons.troubleshoot);

  const ServiceCategory(this.icon);

  final IconData icon;
}

/// Позиция прайса услуг.
///
/// Названия здесь — человеческие, а не как в 1С: в прайсе позиции записаны
/// сокращениями и с ценой прямо в названии («Замена масла в АКПП (12000)
/// вариатор, с балкой»). Что именно входит в услугу, выносим в [note].
class ServiceItem {
  /// Понятное пользователю название, например «Замена моторного масла».
  final String title;

  /// Уточнение: для каких машин или что входит. Пустая строка — не показываем.
  final String note;

  /// Текст скидки по акции, например «Скидка 50%». null — обычная позиция.
  final String? promo;

  final ServiceCategory category;

  /// Цена в тенге (KZT).
  final int price;

  const ServiceItem({
    required this.title,
    required this.category,
    required this.price,
    this.note = '',
    this.promo,
  });

  bool get isPromo => promo != null;

  /// По чему ищем в строке поиска: название и уточнение.
  String get searchText => '$title $note'.toLowerCase();
}
