import '../models/product.dart';

const _meat = {ProductTag.meat};
const _fish = {ProductTag.fish};
const _dairy = {ProductTag.dairy};
const _gluten = {ProductTag.gluten};

/// Catalogue of staple products. Prices are approximate average shelf prices
/// in Moscow (₽) and serve as the starter database until the first scrape.
const List<Product> kProducts = [
  // ---- Крупы и макароны
  Product(
      id: 'rice', name: 'Рис круглозёрный', category: ProductCategory.grains,
      packGrams: 900, packLabel: '900 г', kcal: 330, basePrice: 115,
      query: 'рис круглозерный', mustContain: [['рис']],
      exclude: ['хлопья', 'лапша', 'бумага', 'уксус', 'пакетик', 'отвар']),
  Product(
      id: 'buckwheat', name: 'Гречка', category: ProductCategory.grains,
      packGrams: 900, packLabel: '900 г', kcal: 313, basePrice: 95,
      query: 'крупа гречневая ядрица', mustContain: [['греч']],
      exclude: ['хлопья', 'лапша', 'хлебц', 'мука', 'пакетик']),
  Product(
      id: 'oats', name: 'Овсяные хлопья', category: ProductCategory.grains,
      packGrams: 400, packLabel: '400 г', kcal: 352, basePrice: 70,
      tags: _gluten, query: 'овсяные хлопья геркулес',
      mustContain: [['овсян'], ['геркулес']],
      exclude: ['печенье', 'батончик', 'каша быстр', 'молоко', 'гранола']),
  Product(
      id: 'pasta', name: 'Макароны', category: ProductCategory.grains,
      packGrams: 450, packLabel: '450 г', kcal: 344, basePrice: 85,
      tags: _gluten, query: 'макароны спагетти', mustContain: [['макарон'], ['спагетти'], ['рожки'], ['перья']],
      exclude: ['сыр', 'быстрого', 'соус', 'готов']),
  Product(
      id: 'millet', name: 'Пшено', category: ProductCategory.grains,
      packGrams: 800, packLabel: '800 г', kcal: 342, basePrice: 65,
      query: 'крупа пшено', mustContain: [['пшен']], exclude: ['хлопья', 'пакетик']),
  Product(
      id: 'lentils', name: 'Чечевица красная', category: ProductCategory.grains,
      packGrams: 450, packLabel: '450 г', kcal: 314, basePrice: 125,
      query: 'чечевица красная', mustContain: [['чечевиц']], exclude: ['суп', 'паста', 'чипсы']),
  Product(
      id: 'chickpeas', name: 'Нут', category: ProductCategory.grains,
      packGrams: 450, packLabel: '450 г', kcal: 309, basePrice: 135,
      query: 'нут', mustContain: [['нут']], exclude: ['хумус', 'паста', 'чипсы', 'мука']),

  // ---- Хлеб и мука
  Product(
      id: 'bread', name: 'Хлеб', category: ProductCategory.bakery,
      packGrams: 400, packLabel: '400 г', kcal: 250, basePrice: 55,
      tags: _gluten, query: 'хлеб нарезка', mustContain: [['хлеб'], ['батон']],
      exclude: ['хлебцы', 'сухари', 'лаваш', 'гренки', 'печь', 'смесь']),
  Product(
      id: 'flour', name: 'Мука пшеничная', category: ProductCategory.bakery,
      packGrams: 1000, packLabel: '1 кг', kcal: 334, basePrice: 75,
      tags: _gluten, query: 'мука пшеничная', mustContain: [['мука', 'пшенич']],
      exclude: ['блин', 'смесь', 'цельнозерн']),

  // ---- Мясо и птица
  Product(
      id: 'chicken_breast', name: 'Куриное филе', category: ProductCategory.meat,
      packGrams: 1000, packLabel: '1 кг', kcal: 113, basePrice: 480,
      tags: _meat, query: 'филе грудки куриное охлажденное',
      mustContain: [['филе', 'кур'], ['грудк', 'кур'], ['филе', 'цыпл']],
      exclude: ['копчен', 'варен', 'панир', 'наггет', 'шашлык', 'маринад', 'бедр', 'индейк']),
  Product(
      id: 'chicken_thigh', name: 'Куриные бёдра', category: ProductCategory.meat,
      packGrams: 900, packLabel: '900 г', kcal: 185, basePrice: 330,
      tags: _meat, query: 'бедро куриное охлажденное',
      mustContain: [['бедр', 'кур'], ['бедр', 'цыпл'], ['бедр', 'брой']],
      exclude: ['копчен', 'филе бедра', 'гриль', 'маринад', 'готов']),
  Product(
      id: 'mince', name: 'Фарш домашний', category: ProductCategory.meat,
      packGrams: 400, packLabel: '400 г', kcal: 263, basePrice: 270,
      tags: _meat, query: 'фарш домашний', mustContain: [['фарш']],
      exclude: ['кур', 'индейк', 'рыб', 'котлет', 'пельмен']),
  Product(
      id: 'pork', name: 'Свинина (лопатка)', category: ProductCategory.meat,
      packGrams: 500, packLabel: '500 г', kcal: 259, basePrice: 300,
      tags: _meat, query: 'свинина лопатка', mustContain: [['свин']],
      exclude: ['фарш', 'копчен', 'варен', 'колбас', 'тушен', 'сало', 'шашлык', 'ребр']),
  Product(
      id: 'beef', name: 'Говядина', category: ProductCategory.meat,
      packGrams: 500, packLabel: '500 г', kcal: 187, basePrice: 480,
      tags: _meat, query: 'говядина гуляш', mustContain: [['говя']],
      exclude: ['фарш', 'тушен', 'копчен', 'колбас', 'бульон', 'корм', 'стейк']),
  Product(
      id: 'sausages', name: 'Сосиски', category: ProductCategory.meat,
      packGrams: 450, packLabel: '450 г', kcal: 266, basePrice: 290,
      tags: {ProductTag.meat, ProductTag.dairy}, query: 'сосиски молочные',
      mustContain: [['сосиск']], exclude: ['тесте', 'кур']),

  // ---- Рыба
  Product(
      id: 'pollock', name: 'Минтай филе', category: ProductCategory.fish,
      packGrams: 800, packLabel: '800 г', kcal: 72, basePrice: 330,
      tags: _fish, query: 'минтай филе замороженное', mustContain: [['минта']],
      exclude: ['палочк', 'панир', 'копчен', 'икра', 'сушен', 'консерв']),
  Product(
      id: 'tuna', name: 'Тунец консервированный', category: ProductCategory.fish,
      packGrams: 185, packLabel: '185 г', kcal: 96, basePrice: 175,
      tags: _fish, query: 'тунец консервированный', mustContain: [['тунец']],
      exclude: ['корм', 'кошек', 'салат', 'паштет']),

  // ---- Молочное и яйца
  Product(
      id: 'milk', name: 'Молоко 2,5%', category: ProductCategory.dairy,
      packGrams: 930, packLabel: '930 мл', kcal: 52, basePrice: 95,
      tags: _dairy, query: 'молоко 2,5%', mustContain: [['молоко']],
      exclude: ['шоколад', 'сгущ', 'коктейль', 'кокос', 'овсян', 'миндал', 'соев',
        'детск', 'банан', 'клубн', 'сухое', 'козье', 'безлактоз', 'каша']),
  Product(
      id: 'kefir', name: 'Кефир 2,5%', category: ProductCategory.dairy,
      packGrams: 930, packLabel: '930 мл', kcal: 50, basePrice: 100,
      tags: _dairy, query: 'кефир 2,5%', mustContain: [['кефир']],
      exclude: ['детск', 'био', 'фрукт']),
  Product(
      id: 'sour_cream', name: 'Сметана 15%', category: ProductCategory.dairy,
      packGrams: 300, packLabel: '300 г', kcal: 158, basePrice: 95,
      tags: _dairy, query: 'сметана 15%', mustContain: [['сметан']],
      exclude: ['продукт', 'соус', 'чипсы', 'торт', 'лук']),
  Product(
      id: 'cottage_cheese', name: 'Творог 5%', category: ProductCategory.dairy,
      packGrams: 300, packLabel: '300 г', kcal: 121, basePrice: 145,
      tags: _dairy, query: 'творог 5%', mustContain: [['творог']],
      exclude: ['сырок', 'масса', 'десерт', 'запекан', 'глазир', 'сырник', 'детск', 'творожн']),
  Product(
      id: 'cheese', name: 'Сыр полутвёрдый', category: ProductCategory.dairy,
      packGrams: 200, packLabel: '200 г', kcal: 350, basePrice: 230,
      tags: _dairy, query: 'сыр российский', mustContain: [['сыр']],
      exclude: ['сырок', 'плавлен', 'творож', 'сырники', 'продукт', 'чипс', 'соус', 'колбас']),
  Product(
      id: 'butter', name: 'Масло сливочное 82,5%', category: ProductCategory.dairy,
      packGrams: 180, packLabel: '180 г', kcal: 748, basePrice: 230,
      tags: _dairy, query: 'масло сливочное 82,5%', mustContain: [['масло', 'сливоч']],
      exclude: ['спред', 'топлен', 'шоколад', 'раститель']),
  Product(
      id: 'eggs', name: 'Яйца С1', category: ProductCategory.dairy,
      packGrams: 550, packLabel: '10 шт', kcal: 157, basePrice: 120,
      tags: {ProductTag.egg}, query: 'яйца куриные с1 10 шт',
      mustContain: [['яйц', 'кур'], ['яйц', 'с1'], ['яйц', 'с0']],
      exclude: ['перепел', 'шоколад', 'киндер', 'игруш']),

  // ---- Овощи
  Product(
      id: 'potato', name: 'Картофель', category: ProductCategory.vegetables,
      packGrams: 1000, packLabel: '1 кг', kcal: 77, basePrice: 55,
      query: 'картофель', mustContain: [['картоф']],
      exclude: ['чипс', 'фри', 'пюре', 'хлопья', 'драник', 'молод', 'запеч', 'крахмал']),
  Product(
      id: 'onion', name: 'Лук репчатый', category: ProductCategory.vegetables,
      packGrams: 1000, packLabel: '1 кг', kcal: 41, basePrice: 45,
      query: 'лук репчатый', mustContain: [['лук', 'репчат'], ['лук']],
      exclude: ['зелен', 'порей', 'красный', 'жарен', 'сушен', 'чипс', 'кольца', 'сметан']),
  Product(
      id: 'carrot', name: 'Морковь', category: ProductCategory.vegetables,
      packGrams: 1000, packLabel: '1 кг', kcal: 35, basePrice: 50,
      query: 'морковь', mustContain: [['морков']],
      exclude: ['корейск', 'сок', 'по-корейски', 'салат', 'мини']),
  Product(
      id: 'cabbage', name: 'Капуста белокочанная', category: ProductCategory.vegetables,
      packGrams: 1000, packLabel: '1 кг', kcal: 27, basePrice: 35,
      query: 'капуста белокочанная', mustContain: [['капуст', 'белокоч'], ['капуст']],
      exclude: ['квашен', 'морская', 'пекин', 'брокк', 'цветн', 'брюссел', 'салат', 'тушен']),
  Product(
      id: 'beet', name: 'Свёкла', category: ProductCategory.vegetables,
      packGrams: 1000, packLabel: '1 кг', kcal: 42, basePrice: 50,
      query: 'свекла', mustContain: [['свекл'], ['свёкл']],
      exclude: ['варен', 'салат', 'сок', 'чипс', 'маринов']),
  Product(
      id: 'tomato', name: 'Помидоры', category: ProductCategory.vegetables,
      packGrams: 1000, packLabel: '1 кг', kcal: 20, basePrice: 260,
      query: 'томаты помидоры', mustContain: [['томат'], ['помидор']],
      exclude: ['паста', 'сок', 'соус', 'вялен', 'консерв', 'маринов', 'черри', 'кетчуп', 'собствен']),
  Product(
      id: 'cucumber', name: 'Огурцы', category: ProductCategory.vegetables,
      packGrams: 1000, packLabel: '1 кг', kcal: 15, basePrice: 210,
      query: 'огурцы', mustContain: [['огур']],
      exclude: ['маринов', 'солен', 'консерв', 'корнишон', 'малосол']),
  Product(
      id: 'bell_pepper', name: 'Перец болгарский', category: ProductCategory.vegetables,
      packGrams: 500, packLabel: '500 г', kcal: 27, basePrice: 220,
      query: 'перец сладкий', mustContain: [['перец', 'слад'], ['перец', 'болгар']],
      exclude: ['фарширован', 'маринов', 'молот', 'чили', 'консерв']),
  Product(
      id: 'zucchini', name: 'Кабачки', category: ProductCategory.vegetables,
      packGrams: 1000, packLabel: '1 кг', kcal: 24, basePrice: 140,
      query: 'кабачки', mustContain: [['кабач']], exclude: ['икра', 'консерв', 'жарен']),
  Product(
      id: 'garlic', name: 'Чеснок', category: ProductCategory.vegetables,
      packGrams: 100, packLabel: '100 г', kcal: 143, basePrice: 45,
      query: 'чеснок', mustContain: [['чеснок']],
      exclude: ['сушен', 'молот', 'соус', 'гренки', 'маринов', 'гранул', 'чипс', 'хлеб']),
  Product(
      id: 'mushrooms', name: 'Шампиньоны', category: ProductCategory.vegetables,
      packGrams: 400, packLabel: '400 г', kcal: 27, basePrice: 170,
      query: 'шампиньоны', mustContain: [['шампиньон']],
      exclude: ['маринов', 'консерв', 'суп', 'жульен', 'чипс', 'пицц']),

  // ---- Фрукты
  Product(
      id: 'apple', name: 'Яблоки', category: ProductCategory.fruits,
      packGrams: 1000, packLabel: '1 кг', kcal: 47, basePrice: 140,
      query: 'яблоки', mustContain: [['яблок']],
      exclude: ['сок', 'пюре', 'чипс', 'сушен', 'пирог', 'нектар', 'джем', 'уксус', 'компот', 'детск']),
  Product(
      id: 'banana', name: 'Бананы', category: ProductCategory.fruits,
      packGrams: 1000, packLabel: '1 кг', kcal: 95, basePrice: 150,
      query: 'бананы', mustContain: [['банан']],
      exclude: ['чипс', 'сушен', 'пюре', 'сок', 'молоко', 'коктейль', 'йогурт', 'детск', 'мини']),

  // ---- Консервы и заморозка
  Product(
      id: 'frozen_veg', name: 'Овощная смесь замороженная', category: ProductCategory.canned,
      packGrams: 400, packLabel: '400 г', kcal: 40, basePrice: 140,
      query: 'овощная смесь замороженная', mustContain: [['смесь', 'овощ'], ['овощи', 'заморож']],
      exclude: ['рис', 'соус', 'гриб']),
  Product(
      id: 'green_peas', name: 'Горошек зелёный', category: ProductCategory.canned,
      packGrams: 400, packLabel: '400 г', kcal: 55, basePrice: 95,
      query: 'горошек зеленый консервированный', mustContain: [['горош']],
      exclude: ['чипс', 'суп', 'шоколад', 'душист', 'перец']),
  Product(
      id: 'beans', name: 'Фасоль консервированная', category: ProductCategory.canned,
      packGrams: 400, packLabel: '400 г', kcal: 99, basePrice: 110,
      query: 'фасоль консервированная', mustContain: [['фасол']],
      exclude: ['стручк', 'спарж', 'суп', 'чипс', 'сухая']),
  Product(
      id: 'tomato_paste', name: 'Томатная паста', category: ProductCategory.canned,
      packGrams: 270, packLabel: '270 г', kcal: 102, basePrice: 110,
      query: 'томатная паста', mustContain: [['томатн', 'паст']],
      exclude: ['соус', 'кетчуп', 'аджика']),

  // ---- Прочее
  Product(
      id: 'oil', name: 'Масло подсолнечное', category: ProductCategory.other,
      packGrams: 920, packLabel: '1 л', kcal: 899, basePrice: 150,
      query: 'масло подсолнечное рафинированное', mustContain: [['масло', 'подсолн']],
      exclude: ['сливоч', 'спред', 'семечк']),
  Product(
      id: 'sugar', name: 'Сахар', category: ProductCategory.other,
      packGrams: 1000, packLabel: '1 кг', kcal: 398, basePrice: 85,
      query: 'сахар песок', mustContain: [['сахар']],
      exclude: ['пудра', 'тростник', 'ванил', 'заменит', 'кубик', 'рафинад', 'без сахара', 'сироп']),
  Product(
      id: 'walnuts', name: 'Грецкие орехи', category: ProductCategory.other,
      packGrams: 150, packLabel: '150 г', kcal: 654, basePrice: 220,
      query: 'грецкие орехи очищенные', mustContain: [['грецк']],
      exclude: ['шоколад', 'смесь', 'торт', 'батончик', 'масло']),
];

final Map<String, Product> kProductById = {for (final p in kProducts) p.id: p};
