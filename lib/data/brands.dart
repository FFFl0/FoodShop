/// Popular brands per product, for the starter database. The first brand is
/// usually the cheapest, the next ones gradually more expensive. Every store
/// also adds its own label ([Shop.ownLabel]). Loose goods (vegetables,
/// fruit) have no brands.
const Map<String, List<String>> kProductBrands = {
  'rice': ['Увелка', 'Мистраль', 'Националь'],
  'buckwheat': ['Увелка', 'Ярмарка', 'Мистраль'],
  'oats': ['Русский продукт', 'Ясно солнышко', 'Myllyn Paras'],
  'pasta': ['Шебекинские', 'Макфа', 'Barilla'],
  'millet': ['Увелка', 'Мистраль'],
  'lentils': ['Агро-Альянс', 'Увелка', 'Мистраль'],
  'chickpeas': ['Агро-Альянс', 'Мистраль'],
  'bread': ['Черёмушки', 'Коломенское', 'Хлебный дом'],
  'flour': ['Алейка', 'Макфа', 'Увелка'],
  'chicken_breast': ['Приосколье', 'Петелинка', 'Мираторг'],
  'chicken_thigh': ['Приосколье', 'Петелинка', 'Мираторг'],
  'mince': ['Ближние Горки', 'Черкизово', 'Мираторг'],
  'pork': ['Черкизово', 'Мираторг'],
  'beef': ['Праймбиф', 'Мираторг'],
  'sausages': ['Вязанка', 'Папа может', 'Останкино'],
  'pollock': ['Меридиан', 'Vici', 'Русское море'],
  'tuna': ['5 морей', 'Fortuna', 'Магуро'],
  'milk': ['Весёлый молочник', 'Домик в деревне', 'Простоквашино', 'Parmalat'],
  'kefir': ['Весёлый молочник', 'Простоквашино', 'Домик в деревне'],
  'sour_cream': ['Брест-Литовск', 'Простоквашино', 'Домик в деревне'],
  'cottage_cheese': ['Свитлогорье', 'Савушкин', 'Простоквашино'],
  'cheese': ['Сыробогатов', 'Брест-Литовск', 'Ламбер'],
  'butter': ['Экомилк', 'Брест-Литовск', 'Простоквашино'],
  'eggs': ['Роскар', 'Окское', 'Синявинская'],
  'frozen_veg': ['4 сезона', 'Морозко', 'Hortex'],
  'green_peas': ['6 соток', 'Глобус', 'Bonduelle'],
  'beans': ['Глобус', 'Heinz', 'Bonduelle'],
  'tomato_paste': ['Помидорка', 'Пиканта', 'Heinz'],
  'oil': ['Золотая семечка', 'Слобода', 'Олейна'],
  'sugar': ['Русский сахар', 'Чайкофский'],
  'walnuts': ['Kingnuts', 'Семушка'],
};

/// Price multipliers for brands in list order (the store label is cheaper).
const double kOwnLabelMultiplier = 0.82;
const List<double> kBrandMultipliers = [1.0, 1.1, 1.22, 1.35];

/// All known brands — for recognising the brand in a store product name.
final Set<String> kKnownBrands = {for (final l in kProductBrands.values) ...l};

/// Product icons — shown when the site has no photo.
const Map<String, String> kProductEmoji = {
  'rice': '🍚', 'buckwheat': '🌾', 'oats': '🥣', 'pasta': '🍝', 'millet': '🌾',
  'lentils': '🫘', 'chickpeas': '🫘', 'bread': '🍞', 'flour': '🌾',
  'chicken_breast': '🍗', 'chicken_thigh': '🍗', 'mince': '🥩', 'pork': '🥩',
  'beef': '🥩', 'sausages': '🌭', 'pollock': '🐟', 'tuna': '🐟',
  'milk': '🥛', 'kefir': '🥛', 'sour_cream': '🥄', 'cottage_cheese': '🧀',
  'cheese': '🧀', 'butter': '🧈', 'eggs': '🥚',
  'potato': '🥔', 'onion': '🧅', 'carrot': '🥕', 'cabbage': '🥬', 'beet': '🍠',
  'tomato': '🍅', 'cucumber': '🥒', 'bell_pepper': '🫑', 'zucchini': '🥒',
  'garlic': '🧄', 'mushrooms': '🍄', 'apple': '🍎', 'banana': '🍌',
  'frozen_veg': '🥦', 'green_peas': '🫛', 'beans': '🫘', 'tomato_paste': '🥫',
  'oil': '🌻', 'sugar': '🍬', 'walnuts': '🌰',
};
