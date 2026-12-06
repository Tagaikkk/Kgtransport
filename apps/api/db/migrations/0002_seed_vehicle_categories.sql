-- 0002 — справочник категорий техники (ru/ky).
-- spec_schema.required — обязательные характеристики: их проверяет API и подсвечивает форма в приложении.
-- Тексты на кыргызском — черновик, нужна вычитка носителем языка.
INSERT INTO vehicle_categories (code, modules, name_ru, name_ky, icon, spec_schema, sort_order) VALUES
  ('sedan',       '{intercity}',     'Легковой автомобиль',          'Жеңил унаа',                       'car',         '{"required": ["seats"]}',                                     10),
  ('minivan',     '{intercity}',     'Минивэн',                      'Минивэн',                          'minivan',     '{"required": ["seats"]}',                                     20),
  ('microbus',    '{intercity}',     'Микроавтобус',                 'Микроавтобус',                     'bus',         '{"required": ["seats"]}',                                     30),
  ('porter',      '{cargo}',         'Портер (до 1,5 т)',            'Портер (1,5 т чейин)',             'porter',      '{"required": ["payload_kg"]}',                                40),
  ('sprinter',    '{cargo}',         'Спринтер / Газель (до 3,5 т)', 'Спринтер / Газель (3,5 т чейин)',  'van',         '{"required": ["payload_kg"]}',                                50),
  ('truck_10t',   '{cargo}',         'Грузовик (до 10 т)',           'Жүк ташуучу унаа (10 т чейин)',    'truck',       '{"required": ["payload_kg"]}',                                60),
  ('fura',        '{cargo}',         'Фура (20+ т)',                 'Фура (20+ т)',                     'semi',        '{"required": ["payload_kg"]}',                                70),
  ('dump_truck',  '{cargo,special}', 'Самосвал',                     'Самосвал',                         'dump_truck',  '{"required": ["payload_kg"]}',                                80),
  ('excavator',   '{special}',       'Экскаватор',                   'Экскаватор',                       'excavator',   '{"required": ["bucket_volume_m3"]}',                          90),
  ('backhoe',     '{special}',       'Экскаватор-погрузчик',         'Экскаватор-жүктөгүч',              'backhoe',     '{"required": ["bucket_volume_m3"]}',                         100),
  ('manipulator', '{special}',       'Манипулятор',                  'Манипулятор',                      'manipulator', '{"required": ["payload_kg", "lift_capacity_t", "boom_reach_m"]}', 110),
  ('crane',       '{special}',       'Автокран',                     'Автокран',                         'crane',       '{"required": ["lift_capacity_t", "boom_reach_m"]}',          120),
  ('tow_truck',   '{special}',       'Эвакуатор',                    'Эвакуатор',                        'tow_truck',   '{"required": ["payload_kg"]}',                               130);
