import 'service_item.dart';

/// Прайс услуг по городам: ключ — id города из справочника `core/utils/cities.dart`.
///
/// Жанаозена (id 4) в прайсе пока нет — экран услуг для него покажет пустое
/// состояние. Данные статичные: отдельного эндпоинта под услуги ещё нет.
///
/// Каждая услуга — одна позиция. В 1С одна и та же услуга заведена
/// несколькими строками под разные машины и условия; цены в приложении не
/// показываем, поэтому варианты схлопнуты в одну позицию (цена — базовая,
/// минимальная). Все замены масла — двигатель, коробка, мосты, раздатка,
/// гидроусилитель — одна услуга «Замена масла». Позиции идут по смыслу, а не по алфавиту, как в 1С.
const Map<int, List<ServiceItem>> kServicesByCityId = {
  1: _aktau,
  2: _aktobe,
  3: _atyrau,
};

const List<ServiceItem> _aktau = [
  ServiceItem(
    title: 'Замена масла',
    note: 'Двигатель, АКПП, механика, мосты, раздатка, гидроусилитель',
    category: ServiceCategory.engineOil,
    price: 1000,
  ),
  ServiceItem(
    title: 'Адаптация АКПП',
    note: 'Настройка коробки после замены масла',
    category: ServiceCategory.diagnostics,
    price: 3000,
  ),
  ServiceItem(
    title: 'Замена антифриза',
    category: ServiceCategory.coolant,
    price: 6000,
  ),
  ServiceItem(
    title: 'Замена тормозной жидкости',
    category: ServiceCategory.brakeFluid,
    price: 10000,
  ),
  ServiceItem(
    title: 'Замена тормозных колодок',
    category: ServiceCategory.brakes,
    price: 2000,
  ),
  ServiceItem(
    title: 'Чистка печки',
    category: ServiceCategory.heater,
    price: 10000,
  ),
  ServiceItem(
    title: 'Диагностика кондиционера',
    note: 'Проверка уровня фреона',
    category: ServiceCategory.climate,
    price: 5000,
  ),
  ServiceItem(
    title: 'Заправка кондиционера фреоном',
    category: ServiceCategory.climate,
    price: 2000,
  ),
  ServiceItem(
    title: 'Замена воздушного фильтра',
    category: ServiceCategory.airFilter,
    price: 200,
  ),
  ServiceItem(
    title: 'Замена салонного фильтра',
    category: ServiceCategory.cabinFilter,
    price: 200,
  ),
  ServiceItem(
    title: 'Замена топливного фильтра',
    category: ServiceCategory.fuelFilter,
    price: 2500,
  ),
  ServiceItem(
    title: 'Замена свечей зажигания',
    category: ServiceCategory.spark,
    price: 4000,
  ),
  ServiceItem(
    title: 'Комплексная смазка узлов',
    category: ServiceCategory.grease,
    price: 5000,
  ),
  ServiceItem(
    title: 'Смазка крестовин и шкворней',
    category: ServiceCategory.grease,
    price: 3500,
  ),
];

const List<ServiceItem> _aktobe = [
  ServiceItem(
    title: 'Замена масла',
    note: 'Двигатель, АКПП, механика, мосты, раздатка, гидроусилитель',
    promo: 'Скидка 50% на АКПП',
    category: ServiceCategory.engineOil,
    price: 1000,
  ),
  ServiceItem(
    title: 'Замена антифриза',
    promo: 'Скидка 50%',
    category: ServiceCategory.coolant,
    price: 3000,
  ),
  ServiceItem(
    title: 'Замена тормозных колодок',
    category: ServiceCategory.brakes,
    price: 3000,
  ),
  ServiceItem(
    title: 'Чистка печки',
    category: ServiceCategory.heater,
    price: 7000,
  ),
  ServiceItem(
    title: 'Замена топливного фильтра',
    category: ServiceCategory.fuelFilter,
    price: 1000,
  ),
  ServiceItem(
    title: 'Замена свечей зажигания',
    category: ServiceCategory.spark,
    price: 4000,
  ),
  ServiceItem(
    title: 'Комплексная смазка узлов',
    category: ServiceCategory.grease,
    price: 4000,
  ),
  ServiceItem(
    title: 'Смазка крестовин и шкворней',
    category: ServiceCategory.grease,
    price: 2000,
  ),
];

const List<ServiceItem> _atyrau = [
  ServiceItem(
    title: 'Замена масла',
    note: 'Двигатель, АКПП, механика, мосты, раздатка, гидроусилитель',
    promo: 'Скидка 50% на АКПП',
    category: ServiceCategory.engineOil,
    price: 1000,
  ),
  ServiceItem(
    title: 'Замена антифриза',
    promo: 'Скидка 50%',
    category: ServiceCategory.coolant,
    price: 3000,
  ),
  ServiceItem(
    title: 'Замена тормозных колодок',
    category: ServiceCategory.brakes,
    price: 3000,
  ),
  ServiceItem(
    title: 'Замена топливного фильтра',
    category: ServiceCategory.fuelFilter,
    price: 2000,
  ),
  ServiceItem(
    title: 'Замена свечей зажигания',
    category: ServiceCategory.spark,
    price: 2000,
  ),
  ServiceItem(
    title: 'Комплексная смазка узлов',
    category: ServiceCategory.grease,
    price: 4000,
  ),
  ServiceItem(
    title: 'Смазка крестовин и шкворней',
    category: ServiceCategory.grease,
    price: 2000,
  ),
];
