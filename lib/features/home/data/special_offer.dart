/// Акция на главной: заголовок со скидкой и строка-пояснение.
class SpecialOffer {
  final String title;
  final String description;

  const SpecialOffer({required this.title, required this.description});
}

/// Акции по id города из справочника `core/utils/cities.dart`.
///
/// Пока данные статичные: отдельного метода 1С под акции нет, `/checkUser`
/// их не возвращает. Города без акций сюда не попадают — блок
/// «Спецпредложения» для них не показывается.
const Map<int, List<SpecialOffer>> kSpecialOffersByCityId = {
  // Актобе
  2: [
    SpecialOffer(
      title: 'Замена АКПП -50%',
      description: 'Меняем масло в АКПП со скидкой 50%',
    ),
  ],
  // Атырау
  4: [
    SpecialOffer(
      title: 'Замена АКПП -50%',
      description: 'Меняем масло в АКПП со скидкой 50%',
    ),
  ],
};

/// Акции выбранного города; пустой список, если их там нет.
List<SpecialOffer> specialOffersForCity(int cityId) =>
    kSpecialOffersByCityId[cityId] ?? const <SpecialOffer>[];
