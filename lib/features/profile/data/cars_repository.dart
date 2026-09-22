import '../../../core/api/api_client.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/utils/phone_utils.dart';
import 'car.dart';
import 'car_oil_change.dart';
import 'car_reference.dart';
import 'oil_change_receipt.dart';

class CarsRepository {
  final ApiClient _api;

  CarsRepository({ApiClient? api}) : _api = api ?? ApiClient();

  /// Список машин пользователя (`/getCars?phone=...`).
  Future<List<Car>> getCars(String phone) async {
    final normalized = _normalized(phone);
    final list = await _api.getJsonList('/getCars', query: {'phone': normalized});
    return list
        .whereType<Map<String, dynamic>>()
        .map(Car.fromJson)
        .toList(growable: false);
  }

  /// Справочник марок (`/getMarks`).
  Future<List<CarMark>> getMarks() async {
    final list = await _api.getJsonList('/getMarks');
    return list
        .whereType<Map<String, dynamic>>()
        .map(CarMark.fromJson)
        .toList(growable: false);
  }

  /// Модели выбранной марки (`/getModels?mark_id=...`).
  Future<List<CarModel>> getModels(int markId) async {
    final list = await _api
        .getJsonList('/getModels', query: {'mark_id': markId.toString()});
    return list
        .whereType<Map<String, dynamic>>()
        .map(CarModel.fromJson)
        .toList(growable: false);
  }

  /// Добавляет машину (`/createCar`, POST form-encoded). Возвращает созданную.
  Future<Car> createCar(String phone, int modelId) async {
    final normalized = _normalized(phone);
    final json = await _api.postForm(
      '/createCar',
      body: {'phone': normalized, 'model_id': modelId.toString()},
    );
    return Car.fromJson(json);
  }

  /// Доступные чеки замены масла пользователя (`/getOilChangeHistory`).
  Future<List<OilChangeReceipt>> getOilChangeHistory(String phone) async {
    final normalized = _normalized(phone);
    final list = await _api
        .getJsonList('/getOilChangeHistory', query: {'phone': normalized});
    return list
        .whereType<Map<String, dynamic>>()
        .map(OilChangeReceipt.fromJson)
        .toList(growable: false);
  }

  /// Замены масла конкретной машины (`/getCarOilChanges?car_id=&phone=`).
  Future<List<CarOilChange>> getCarOilChanges(int carId, String phone) async {
    final normalized = _normalized(phone);
    final list = await _api.getJsonList(
      '/getCarOilChanges',
      query: {'car_id': carId.toString(), 'phone': normalized},
    );
    return list
        .whereType<Map<String, dynamic>>()
        .map(CarOilChange.fromJson)
        .toList(growable: false);
  }

  /// Привязывает замену масла к машине (`/createOilChange`, POST form-encoded).
  Future<void> createOilChange({
    required int carId,
    required String number,
    required String mileage,
  }) async {
    await _api.postForm('/createOilChange', body: {
      'car_id': carId.toString(),
      'number': number,
      'mileage': mileage,
    });
  }

  String _normalized(String phone) {
    final normalized = normalizePhone(phone);
    if (normalized == null) {
      throw const ApiException('Некорректный номер телефона.');
    }
    return normalized;
  }
}
