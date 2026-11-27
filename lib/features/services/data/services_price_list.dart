import 'service_item.dart';

/// Прайс услуг по городам: ключ — id города из справочника `core/utils/cities.dart`.
///
/// Жанаозена (id 4) в прайсе пока нет — экран услуг для него покажет пустое
/// состояние. Данные статичные: отдельного эндпоинта под услуги ещё нет.
///
/// Позиции идут по смыслу — масло двигателя, коробка, охлаждение, тормоза,
/// фильтры, свечи, смазка, диагностика, — а не по алфавиту, как в 1С.
const Map<int, List<ServiceItem>> kServicesByCityId = {
  1: _aktau,
  2: _aktobe,
  3: _atyrau,
};

const List<ServiceItem> _aktau = [
  // Моторное масло
  ServiceItem(
    title: 'Замена моторного масла',
    note: 'Легковые машины',
    category: ServiceCategory.engineOil,
    price: 2000,
  ),
  ServiceItem(
    title: 'Замена моторного масла',
    note: 'Грузовые машины',
    category: ServiceCategory.engineOil,
    price: 5000,
  ),
  // Коробка, мост, раздатка
  ServiceItem(
    title: 'Замена масла в АКПП',
    note: 'Без снятия поддона',
    category: ServiceCategory.transmission,
    price: 8000,
  ),
  ServiceItem(
    title: 'Замена масла в АКПП',
    note: 'С заменой поддона',
    category: ServiceCategory.transmission,
    price: 10000,
  ),
  ServiceItem(
    title: 'Замена масла в АКПП',
    note: 'Вариатор или коробка с балкой',
    category: ServiceCategory.transmission,
    price: 12000,
  ),
  ServiceItem(
    title: 'Замена масла в АКПП',
    note: 'Со своим маслом',
    category: ServiceCategory.transmission,
    price: 13000,
  ),
  ServiceItem(
    title: 'Замена масла в АКПП',
    note: 'Сложные коробки',
    category: ServiceCategory.transmission,
    price: 15000,
  ),
  ServiceItem(
    title: 'Замена масла в механической коробке',
    category: ServiceCategory.transmission,
    price: 2000,
  ),
  ServiceItem(
    title: 'Замена масла в роботе или механической коробке',
    note: 'Сложные коробки',
    category: ServiceCategory.transmission,
    price: 4000,
  ),
  ServiceItem(
    title: 'Замена масла в мосту и раздатке',
    category: ServiceCategory.transmission,
    price: 2000,
  ),
  ServiceItem(
    title: 'Замена масла в гидроусилителе руля',
    category: ServiceCategory.transmission,
    price: 3000,
  ),
  ServiceItem(
    title: 'Доливка масла в коробку, мост, раздатку',
    category: ServiceCategory.transmission,
    price: 1000,
  ),
  // Настройка коробки
  ServiceItem(
    title: 'Адаптация АКПП',
    note: 'Настройка коробки после замены масла',
    category: ServiceCategory.diagnostics,
    price: 3000,
  ),
  ServiceItem(
    title: 'Адаптация АКПП',
    note: 'Расширенная настройка',
    category: ServiceCategory.diagnostics,
    price: 5000,
  ),
  ServiceItem(
    title: 'Адаптация АКПП с диагностикой',
    note: 'Настройка и проверка ошибок',
    category: ServiceCategory.diagnostics,
    price: 5000,
  ),
  // Охлаждение
  ServiceItem(
    title: 'Замена антифриза на аппарате',
    note: 'Легковые машины',
    category: ServiceCategory.coolant,
    price: 6000,
  ),
  ServiceItem(
    title: 'Замена антифриза на аппарате',
    note: 'Грузовые и сложные машины',
    category: ServiceCategory.coolant,
    price: 8000,
  ),
  ServiceItem(
    title: 'Замена антифриза на аппарате',
    note: 'Со своим антифризом',
    category: ServiceCategory.coolant,
    price: 8000,
  ),
  // Тормоза
  ServiceItem(
    title: 'Замена тормозной жидкости на аппарате',
    category: ServiceCategory.brakes,
    price: 10000,
  ),
  ServiceItem(
    title: 'Замена тормозных колодок',
    note: 'Одна ось: передняя или задняя',
    category: ServiceCategory.brakes,
    price: 2000,
  ),
  ServiceItem(
    title: 'Замена тормозных колодок',
    note: 'Барабанные тормоза',
    category: ServiceCategory.brakes,
    price: 8000,
  ),
  // Климат
  ServiceItem(
    title: 'Чистка печки на аппарате',
    category: ServiceCategory.climate,
    price: 10000,
  ),
  ServiceItem(
    title: 'Чистка печки на аппарате',
    note: 'Двухзонный климат',
    category: ServiceCategory.climate,
    price: 20000,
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
  // Фильтры
  ServiceItem(
    title: 'Замена воздушного фильтра',
    category: ServiceCategory.filters,
    price: 200,
  ),
  ServiceItem(
    title: 'Замена салонного фильтра',
    category: ServiceCategory.filters,
    price: 200,
  ),
  ServiceItem(
    title: 'Замена топливного фильтра',
    note: 'Легковые машины',
    category: ServiceCategory.filters,
    price: 2500,
  ),
  ServiceItem(
    title: 'Замена топливного фильтра',
    note: 'Сложная установка',
    category: ServiceCategory.filters,
    price: 6000,
  ),
  // Свечи
  ServiceItem(
    title: 'Замена свечей зажигания',
    note: 'Рядный двигатель',
    category: ServiceCategory.spark,
    price: 4000,
  ),
  // Смазка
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
  // Моторное масло
  ServiceItem(
    title: 'Замена моторного масла',
    note: 'При покупке масла у нас',
    category: ServiceCategory.engineOil,
    price: 2000,
  ),
  ServiceItem(
    title: 'Замена моторного масла',
    note: 'Со своим маслом',
    category: ServiceCategory.engineOil,
    price: 3000,
  ),
  ServiceItem(
    title: 'Замена моторного масла',
    note: 'Грузовые машины',
    category: ServiceCategory.engineOil,
    price: 5000,
  ),
  // Коробка, мост, раздатка
  ServiceItem(
    title: 'Замена масла в АКПП',
    note: 'Без снятия поддона',
    promo: 'Скидка 50%',
    category: ServiceCategory.transmission,
    price: 4000,
  ),
  ServiceItem(
    title: 'Замена масла в АКПП',
    note: 'С заменой поддона',
    promo: 'Скидка 50%',
    category: ServiceCategory.transmission,
    price: 6000,
  ),
  ServiceItem(
    title: 'Замена масла в АКПП',
    note: 'Вариатор или своё масло',
    promo: 'Скидка 50%',
    category: ServiceCategory.transmission,
    price: 7500,
  ),
  ServiceItem(
    title: 'Замена масла в АКПП',
    note: 'Без снятия поддона',
    category: ServiceCategory.transmission,
    price: 8000,
  ),
  ServiceItem(
    title: 'Замена масла в АКПП',
    note: 'С заменой поддона',
    category: ServiceCategory.transmission,
    price: 12000,
  ),
  ServiceItem(
    title: 'Замена масла в АКПП',
    note: 'Вариатор или своё масло',
    category: ServiceCategory.transmission,
    price: 15000,
  ),
  ServiceItem(
    title: 'Замена масла в механической коробке',
    category: ServiceCategory.transmission,
    price: 2000,
  ),
  ServiceItem(
    title: 'Замена масла в механической коробке',
    note: 'Сложные коробки',
    category: ServiceCategory.transmission,
    price: 4000,
  ),
  ServiceItem(
    title: 'Замена масла в заднем мосту',
    category: ServiceCategory.transmission,
    price: 2000,
  ),
  ServiceItem(
    title: 'Замена масла в переднем мосту',
    category: ServiceCategory.transmission,
    price: 2000,
  ),
  ServiceItem(
    title: 'Замена масла в раздатке и редукторе',
    category: ServiceCategory.transmission,
    price: 2000,
  ),
  ServiceItem(
    title: 'Замена масла в гидроусилителе руля',
    category: ServiceCategory.transmission,
    price: 3000,
  ),
  ServiceItem(
    title: 'Доливка масла в коробку, мост, раздатку',
    category: ServiceCategory.transmission,
    price: 1000,
  ),
  // Охлаждение
  ServiceItem(
    title: 'Замена антифриза',
    note: 'Легковые машины',
    promo: 'Скидка 50%',
    category: ServiceCategory.coolant,
    price: 3000,
  ),
  ServiceItem(
    title: 'Замена антифриза',
    note: 'Сложная система',
    promo: 'Скидка 50%',
    category: ServiceCategory.coolant,
    price: 5000,
  ),
  ServiceItem(
    title: 'Замена антифриза',
    note: 'Легковые машины',
    category: ServiceCategory.coolant,
    price: 6000,
  ),
  ServiceItem(
    title: 'Замена антифриза',
    note: 'Сложная система',
    category: ServiceCategory.coolant,
    price: 10000,
  ),
  // Тормоза
  ServiceItem(
    title: 'Замена тормозных колодок',
    note: 'Легковые, свои колодки',
    category: ServiceCategory.brakes,
    price: 3000,
  ),
  ServiceItem(
    title: 'Замена тормозных колодок',
    note: 'Внедорожники, дисковые тормоза',
    category: ServiceCategory.brakes,
    price: 4000,
  ),
  // Климат
  ServiceItem(
    title: 'Чистка печки',
    category: ServiceCategory.climate,
    price: 7000,
  ),
  // Фильтры
  ServiceItem(
    title: 'Замена топливного фильтра',
    category: ServiceCategory.filters,
    price: 1000,
  ),
  // Свечи
  ServiceItem(
    title: 'Замена свечей зажигания',
    note: 'Без снятия коллектора',
    category: ServiceCategory.spark,
    price: 4000,
  ),
  // Смазка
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
  // Моторное масло
  ServiceItem(
    title: 'Замена моторного масла',
    note: 'При покупке масла у нас',
    category: ServiceCategory.engineOil,
    price: 1500,
  ),
  // Коробка, мост, раздатка
  ServiceItem(
    title: 'Замена масла в АКПП',
    promo: 'Скидка 50%',
    category: ServiceCategory.transmission,
    price: 5000,
  ),
  ServiceItem(
    title: 'Замена масла в АКПП',
    note: 'Вариатор или своё масло',
    promo: 'Скидка 50%',
    category: ServiceCategory.transmission,
    price: 6000,
  ),
  ServiceItem(
    title: 'Замена масла в АКПП',
    note: 'С заменой поддона',
    promo: 'Скидка 50%',
    category: ServiceCategory.transmission,
    price: 6500,
  ),
  ServiceItem(
    title: 'Замена масла в АКПП',
    category: ServiceCategory.transmission,
    price: 10000,
  ),
  ServiceItem(
    title: 'Замена масла в АКПП',
    note: 'Вариатор или своё масло',
    category: ServiceCategory.transmission,
    price: 12000,
  ),
  ServiceItem(
    title: 'Замена масла в АКПП',
    note: 'С заменой поддона',
    category: ServiceCategory.transmission,
    price: 13000,
  ),
  ServiceItem(
    title: 'Замена масла в механической коробке',
    category: ServiceCategory.transmission,
    price: 2000,
  ),
  ServiceItem(
    title: 'Замена масла в механической коробке',
    note: 'Сложные коробки',
    category: ServiceCategory.transmission,
    price: 4000,
  ),
  ServiceItem(
    title: 'Замена масла в заднем мосту',
    category: ServiceCategory.transmission,
    price: 2000,
  ),
  ServiceItem(
    title: 'Замена масла в переднем мосту',
    category: ServiceCategory.transmission,
    price: 2000,
  ),
  ServiceItem(
    title: 'Замена масла в раздатке и редукторе',
    category: ServiceCategory.transmission,
    price: 2000,
  ),
  ServiceItem(
    title: 'Замена масла в гидроусилителе руля',
    category: ServiceCategory.transmission,
    price: 3000,
  ),
  ServiceItem(
    title: 'Доливка масла в коробку, мост, раздатку',
    category: ServiceCategory.transmission,
    price: 1000,
  ),
  // Охлаждение
  ServiceItem(
    title: 'Замена охлаждающей жидкости',
    note: 'Легковые машины',
    promo: 'Скидка 50%',
    category: ServiceCategory.coolant,
    price: 3000,
  ),
  ServiceItem(
    title: 'Замена охлаждающей жидкости',
    note: 'Сложная система',
    promo: 'Скидка 50%',
    category: ServiceCategory.coolant,
    price: 4000,
  ),
  ServiceItem(
    title: 'Замена охлаждающей жидкости',
    category: ServiceCategory.coolant,
    price: 6000,
  ),
  ServiceItem(
    title: 'Замена охлаждающей жидкости',
    note: 'Сложная система',
    category: ServiceCategory.coolant,
    price: 8000,
  ),
  // Тормоза
  ServiceItem(
    title: 'Замена тормозных колодок',
    note: 'Легковые, свои колодки',
    category: ServiceCategory.brakes,
    price: 3000,
  ),
  ServiceItem(
    title: 'Замена тормозных колодок',
    note: 'Внедорожники, дисковые тормоза',
    category: ServiceCategory.brakes,
    price: 4000,
  ),
  // Фильтры
  ServiceItem(
    title: 'Замена топливного фильтра',
    category: ServiceCategory.filters,
    price: 2000,
  ),
  // Свечи
  ServiceItem(
    title: 'Замена свечей зажигания',
    category: ServiceCategory.spark,
    price: 2000,
  ),
  ServiceItem(
    title: 'Замена свечей зажигания',
    note: 'Без снятия коллектора',
    category: ServiceCategory.spark,
    price: 4000,
  ),
  // Смазка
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
