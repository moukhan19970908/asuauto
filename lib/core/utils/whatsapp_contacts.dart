/// WhatsApp для связи по [City.id] из `cities.dart`: у каждого города свой
/// номер. Номер — в международном формате без «+», как его ждёт wa.me.
const Map<int, String> kWhatsAppByCityId = {
  1: '77788084030', // Актау
  2: '77753624991', // Актобе
  3: '77057915086', // Атырау
  4: '77718263080', // Жанаозен
};

/// Ссылка на чат WhatsApp города; null — номера для города нет.
Uri? whatsAppUriForCity(int cityId) {
  final phone = kWhatsAppByCityId[cityId];
  return phone == null ? null : Uri.parse('https://wa.me/$phone');
}
