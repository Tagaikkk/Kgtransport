-- 0003 — гео-справочник: области и населённые пункты КР.
-- search_text = ru + ky + латиница; нормализация: ң→н, ө→о, ү→у, ё→е, дефис → пробел, ъ/ь удаляются, чтобы «Өзгөн», «Озгон» и «uzgen» находили одно и то же.
-- Координаты — центр населённого пункта (приблизительно, для расстояний и карты); полный список сёл — импорт из OSM позже.

CREATE FUNCTION kg_search_norm(t text) RETURNS text LANGUAGE sql IMMUTABLE PARALLEL SAFE AS $$
  SELECT regexp_replace(translate(lower(t), 'ңөүё-ъь', 'ноуе '), '\s+', ' ', 'g')
$$;

CREATE TABLE regions (
  id      smallint PRIMARY KEY,
  name_ru varchar(64) NOT NULL,
  name_ky varchar(64) NOT NULL
);

CREATE TABLE localities (
  id          serial PRIMARY KEY,
  region_id   smallint NOT NULL REFERENCES regions(id),
  kind        varchar(10) NOT NULL CHECK (kind IN ('city', 'town', 'village')),
  name_ru     varchar(80) NOT NULL,
  name_ky     varchar(80) NOT NULL,
  aliases     text NOT NULL DEFAULT '',
  search_text text GENERATED ALWAYS AS (kg_search_norm(name_ru || ' ' || name_ky || ' ' || aliases)) STORED,
  location    geography(Point, 4326) NOT NULL,
  population  int,
  is_popular  boolean NOT NULL DEFAULT false
);
CREATE INDEX ix_localities_search ON localities USING gin (search_text gin_trgm_ops);
CREATE INDEX ix_localities_geo    ON localities USING gist (location);

INSERT INTO regions (id, name_ru, name_ky) VALUES
  (1, 'г. Бишкек',               'Бишкек шаары'),
  (2, 'г. Ош',                   'Ош шаары'),
  (3, 'Чуйская область',         'Чүй облусу'),
  (4, 'Иссык-Кульская область',  'Ысык-Көл облусу'),
  (5, 'Нарынская область',       'Нарын облусу'),
  (6, 'Таласская область',       'Талас облусу'),
  (7, 'Джалал-Абадская область', 'Жалал-Абад облусу'),
  (8, 'Ошская область',          'Ош облусу'),
  (9, 'Баткенская область',      'Баткен облусу');

INSERT INTO localities (region_id, kind, name_ru, name_ky, aliases, location, population, is_popular)
SELECT r, k, ru, ky, al, ST_SetSRID(ST_MakePoint(lng, lat), 4326)::geography, pop, pop_flag
FROM (VALUES
  (1, 'city',    'Бишкек',        'Бишкек',        'bishkek frunze фрунзе',        42.8746, 74.5698, 1100000, true),
  (2, 'city',    'Ош',            'Ош',            'osh',                          40.5283, 72.7985,  330000, true),
  (3, 'city',    'Токмок',        'Токмок',        'tokmok tokmak токмак',         42.8421, 75.3015,   72000, true),
  (3, 'town',    'Кант',          'Кант',          'kant',                         42.8911, 74.8508,   25000, false),
  (3, 'city',    'Кара-Балта',    'Кара-Балта',    'kara-balta karabalta',         42.8142, 73.8481,   50000, true),
  (3, 'town',    'Шопоков',       'Шопоков',       'shopokov',                     42.8264, 74.3152,   12000, false),
  (3, 'town',    'Кемин',         'Кемин',         'kemin',                        42.7860, 75.6916,   10000, false),
  (3, 'village', 'Беловодское',   'Беловодское',   'belovodskoe belovodskoye',     42.8300, 74.1080,   25000, false),
  (3, 'village', 'Сокулук',       'Сокулук',       'sokuluk',                      42.8600, 74.3000,   20000, false),
  (3, 'village', 'Ивановка',      'Ивановка',      'ivanovka',                     42.8880, 75.0830,   15000, false),
  (3, 'village', 'Каинды',        'Кайыңды',       'kaindy kayyndy',               42.8250, 73.6830,   10000, false),
  (4, 'city',    'Каракол',       'Каракол',       'karakol przhevalsk пржевальск', 42.4907, 78.3936,  84000, true),
  (4, 'city',    'Балыкчы',       'Балыкчы',       'balykchy rybachye рыбачье',    42.4600, 76.1870,   48000, true),
  (4, 'town',    'Чолпон-Ата',    'Чолпон-Ата',    'cholpon-ata cholponata',       42.6496, 77.0828,   15000, true),
  (4, 'village', 'Бостери',       'Бостери',       'bosteri',                      42.6450, 77.1700,    5000, false),
  (4, 'village', 'Кызыл-Суу',     'Кызыл-Суу',     'kyzyl-suu pokrovka покровка',  42.3420, 78.0050,   10000, false),
  (4, 'village', 'Бокомбаево',    'Бөкөнбаев',     'bokonbaev bokombaevo',         42.1170, 76.9900,   12000, false),
  (4, 'village', 'Тюп',           'Түп',           'tyup tup',                     42.7270, 78.3640,   12000, false),
  (4, 'village', 'Ананьево',      'Ананьево',      'ananyevo ananevo',             42.7180, 77.6640,    9000, false),
  (4, 'village', 'Тамга',         'Тамга',         'tamga',                        42.1530, 77.5490,    3000, false),
  (5, 'city',    'Нарын',         'Нарын',         'naryn',                        41.4287, 75.9911,   40000, true),
  (5, 'village', 'Кочкор',        'Кочкор',        'kochkor kochkorka кочкорка',   42.2150, 75.7550,   14000, true),
  (5, 'village', 'Ат-Башы',       'Ат-Башы',       'at-bashy atbashi',             41.1700, 75.8000,   13000, false),
  (5, 'village', 'Чаек',          'Чаек',          'chaek',                        41.9300, 74.5100,    6000, false),
  (5, 'village', 'Баетов',        'Баетов',        'baetov',                       41.2600, 74.9500,    5000, false),
  (6, 'city',    'Талас',         'Талас',         'talas',                        42.5228, 72.2427,   40000, true),
  (6, 'village', 'Кызыл-Адыр',    'Кызыл-Адыр',    'kyzyl-adyr kirovka кировское', 42.6200, 71.5900,   10000, false),
  (7, 'city',    'Джалал-Абад',   'Жалал-Абад',    'jalal-abad djalal-abad zhalal-abad жалалабад', 40.9333, 73.0000, 125000, true),
  (7, 'city',    'Таш-Кумыр',     'Таш-Көмүр',     'tash-kumyr tashkomur',         41.3474, 72.2170,   40000, false),
  (7, 'city',    'Кара-Куль',     'Кара-Көл',      'kara-kul karakol-toktogul',    41.6267, 72.6713,   23000, false),
  (7, 'city',    'Майлуу-Суу',    'Майлуу-Суу',    'mailuu-suu mailuusuu',         41.2700, 72.4500,   26000, false),
  (7, 'town',    'Токтогул',      'Токтогул',      'toktogul',                     41.8722, 72.9408,   20000, true),
  (7, 'village', 'Базар-Коргон',  'Базар-Коргон',  'bazar-korgon',                 41.0378, 72.7455,   30000, false),
  (7, 'town',    'Кочкор-Ата',    'Кочкор-Ата',    'kochkor-ata',                  41.0330, 72.4830,   15000, false),
  (7, 'village', 'Массы',         'Массы',         'massy',                        41.0670, 72.6330,   10000, false),
  (7, 'village', 'Казарман',      'Казарман',      'kazarman',                     41.4030, 74.0330,    8000, false),
  (7, 'village', 'Сузак',         'Сузак',         'suzak',                        40.8990, 72.9040,   20000, false),
  (7, 'town',    'Кербен',        'Кербен',        'kerben karavan',               41.4940, 71.7530,   15000, false),
  (7, 'village', 'Ала-Бука',      'Ала-Бука',      'ala-buka',                     41.4000, 71.4400,   12000, false),
  (7, 'village', 'Арсланбоб',     'Арстанбап',     'arslanbob arstanbap',          41.3330, 72.9330,   15000, false),
  (8, 'city',    'Узген',         'Өзгөн',         'uzgen ozgon озгон',            40.7699, 73.3007,   55000, true),
  (8, 'city',    'Кара-Суу',      'Кара-Суу',      'kara-suu karasuu',             40.7036, 72.8671,   25000, true),
  (8, 'town',    'Ноокат',        'Ноокат',        'nookat',                       40.2650, 72.6200,   18000, false),
  (8, 'village', 'Гульча',        'Гүлчө',         'gulcha gulcho',                40.3160, 73.4430,   12000, false),
  (8, 'village', 'Сары-Таш',      'Сары-Таш',      'sary-tash sarytash',           39.7300, 73.2500,    2000, false),
  (8, 'village', 'Араван',        'Араван',        'aravan',                       40.5150, 72.5000,   25000, false),
  (8, 'village', 'Кара-Кульджа',  'Кара-Кулжа',    'kara-kulja kara-kuldzha',      40.6339, 73.5944,   10000, false),
  (8, 'village', 'Дароот-Коргон', 'Дароот-Коргон', 'daroot-korgon',                39.5500, 72.2000,    5000, false),
  (9, 'town',    'Баткен',        'Баткен',        'batken',                       40.0625, 70.8194,   28000, true),
  (9, 'city',    'Сулюкта',       'Сүлүктү',       'sulukta suluktu',              39.9333, 69.5667,   26000, false),
  (9, 'city',    'Кызыл-Кия',     'Кызыл-Кыя',     'kyzyl-kiya kyzylkia',          40.2567, 72.1281,   50000, true),
  (9, 'town',    'Исфана',        'Исфана',        'isfana',                       39.8389, 69.5276,   20000, false),
  (9, 'town',    'Кадамжай',      'Кадамжай',      'kadamjay kadamzhai',           40.1300, 71.7200,   13000, false),
  (9, 'village', 'Айдаркен',      'Айдаркен',      'aidarken haidarken',           39.9500, 71.3300,   10000, false)
) AS v(r, k, ru, ky, al, lat, lng, pop, pop_flag);
