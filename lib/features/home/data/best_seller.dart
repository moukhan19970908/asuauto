import 'package:equatable/equatable.dart';

import '../../../core/api/api_client.dart';

/// Хит продаж с `/getBestSellers`: название и картинка товара.
class BestSeller extends Equatable {
  final int id;
  final String name;

  /// Полный URL картинки (png, jpg или webp).
  final String imageUrl;

  const BestSeller({
    required this.id,
    required this.name,
    required this.imageUrl,
  });

  /// null — запись без названия, такую не показываем.
  static BestSeller? fromJson(Map<String, dynamic> json) {
    final name = (json['name'] ?? '').toString().trim();
    if (name.isEmpty) return null;
    final id = json['id'];
    return BestSeller(
      id: id is int ? id : int.tryParse('$id') ?? 0,
      name: name,
      imageUrl: (json['image'] ?? '').toString().trim(),
    );
  }

  @override
  List<Object?> get props => [id, name, imageUrl];
}

class BestSellersRepository {
  final ApiClient _api;

  BestSellersRepository({ApiClient? api}) : _api = api ?? ApiClient();

  /// Хиты продаж (`/getBestSellers`) в порядке, в котором их отдал сервер.
  Future<List<BestSeller>> getBestSellers() async {
    final list = await _api.getJsonList('/getBestSellers');
    return list
        .whereType<Map<String, dynamic>>()
        .map(BestSeller.fromJson)
        .whereType<BestSeller>()
        .toList(growable: false);
  }
}
