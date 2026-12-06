import { Locale } from './locale';

/**
 * Тексты ошибок API. Клиент показывает `message`, логику строит по стабильному `code`.
 * Кыргызские тексты — черновик, нужна вычитка носителем языка.
 */
const ru = {
  VALIDATION_FAILED: 'Проверьте введённые данные',
  UNAUTHORIZED: 'Требуется авторизация',
  FORBIDDEN: 'Недостаточно прав',
  NOT_FOUND: 'Не найдено',
  TOO_MANY_REQUESTS: 'Слишком много запросов. Попробуйте позже.',
  INTERNAL_ERROR: 'Что-то пошло не так. Попробуйте позже.',
  INVALID_STATE: 'Действие недоступно в текущем статусе',

  INVALID_PHONE: 'Неверный номер. Формат: +996 XXX XXX XXX',
  OTP_RESEND_TOO_EARLY: 'Повторно запросить код можно через {seconds} сек.',
  OTP_TOO_MANY_REQUESTS: 'Слишком много запросов кода. Попробуйте позже.',
  OTP_DELIVERY_FAILED: 'Не удалось отправить код. Попробуйте другой способ.',
  OTP_EXPIRED: 'Код истёк. Запросите новый.',
  OTP_INVALID: 'Неверный код. Осталось попыток: {attemptsLeft}',
  OTP_TOO_MANY_ATTEMPTS: 'Слишком много попыток. Запросите новый код.',
  REFRESH_INVALID: 'Сессия истекла. Войдите заново.',
  USER_BLOCKED: 'Аккаунт заблокирован. Обратитесь в поддержку.',

  INVALID_FILE_KEY: 'Файл не найден или недоступен',
  UNSUPPORTED_FILE_TYPE: 'Этот тип файла не поддерживается',

  DRIVER_ROLE_REQUIRED: 'Переключитесь в режим «Водитель»',
  CATEGORY_NOT_FOUND: 'Категория техники не найдена',
  VEHICLE_NOT_FOUND: 'Транспорт не найден',
  PLATE_ALREADY_REGISTERED: 'Машина с таким госномером уже зарегистрирована',
  INVALID_PLATE: 'Неверный госномер',
  VEHICLE_SPEC_REQUIRED: 'Заполните характеристики: {fields}',
  VEHICLE_UNDER_REVIEW: 'Транспорт на проверке — изменения недоступны',
  PHOTO_LIMIT_REACHED: 'Можно загрузить не более {max} фото',
  PHOTO_NOT_FOUND: 'Фото не найдено',

  VERIFICATION_LOCKED: 'Документы на проверке или уже одобрены — изменить нельзя',
  VERIFICATION_INCOMPLETE: 'Загрузите недостающие документы и данные',
  NOTHING_TO_SUBMIT: 'Нет данных для отправки на проверку',
  LICENSE_EXPIRED: 'Срок действия водительского удостоверения истёк',
  DOCUMENT_TARGET_MISMATCH: 'Документ не относится к этому объекту',

  ADMIN_INVALID_CREDENTIALS: 'Неверный email, пароль или код 2FA',

  LOCALITY_NOT_FOUND: 'Населённый пункт не найден',

  DRIVER_NOT_VERIFIED: 'Пройдите проверку документов водителя',
  VEHICLE_NOT_APPROVED: 'Транспорт ещё не прошёл проверку',
  VEHICLE_NOT_SUITABLE: 'Этот транспорт не подходит для раздела',
  CANNOT_DEAL_WITH_SELF: 'Нельзя откликнуться на собственное объявление',

  INSUFFICIENT_BALANCE: 'Недостаточно средств: нужно {required} сом, на балансе {balance} сом',
  BALANCE_TOO_LOW: 'Пополните баланс до {min} сом или купите смену, чтобы брать заказы',
  SHIFT_NOT_AVAILABLE: 'Смены для этого раздела не продаются',
  SHIFT_REQUIRED: 'Купите смену, чтобы брать заказы в этом разделе',
  AMOUNT_OUT_OF_RANGE: 'Сумма должна быть от {min} до {max} сом',
  PAYMENT_PROVIDER_UNAVAILABLE: 'Этот способ оплаты временно недоступен',

  ROUTE_INVALID: 'Проверьте маршрут: точки не должны повторяться, цена должна расти к концу маршрута',
  DEPARTURE_IN_PAST: 'Время отправления уже прошло',
  NOT_ENOUGH_SEATS: 'Недостаточно свободных мест: осталось {available}',
  PARCELS_NOT_ACCEPTED: 'Водитель не берёт посылки в эту поездку',
  BOOKING_ALREADY_EXISTS: 'У вас уже есть заявка на эту поездку',
  SEGMENT_NOT_ON_ROUTE: 'Поездка не проходит через выбранные пункты',

  ORDER_NOT_AVAILABLE: 'Заказ уже неактуален',
  OFFER_NOT_AVAILABLE: 'Предложение больше не действует',
  OFFER_ALREADY_SENT: 'Вы уже отправили предложение по этому заказу',
  PRICE_MUST_INCREASE: 'Новая цена должна быть выше текущей',
  DRIVER_HAS_ACTIVE_ORDER: 'Сначала завершите текущий заказ',

  EQUIPMENT_UNAVAILABLE: 'Техника сейчас недоступна для заказа',
  OUT_OF_SERVICE_AREA: 'Место работ за пределами радиуса подачи техники ({radius} км)',
  REQUEST_ALREADY_EXISTS: 'У вас уже есть заявка на эту технику',

  REVIEW_NOT_ALLOWED: 'Отзыв можно оставить только после завершённой поездки или заказа',
  REVIEW_ALREADY_EXISTS: 'Вы уже оставили отзыв',
} as const;

export type ErrorCode = keyof typeof ru;

const ky: Record<ErrorCode, string> = {
  VALIDATION_FAILED: 'Киргизилген маалыматтарды текшериңиз',
  UNAUTHORIZED: 'Авторизация талап кылынат',
  FORBIDDEN: 'Укук жетишсиз',
  NOT_FOUND: 'Табылган жок',
  TOO_MANY_REQUESTS: 'Суроо-талаптар өтө көп. Кийинчерээк аракет кылыңыз.',
  INTERNAL_ERROR: 'Бир нерсе туура эмес болду. Кийинчерээк аракет кылыңыз.',
  INVALID_STATE: 'Бул аракет учурдагы статуста жеткиликсиз',

  INVALID_PHONE: 'Номер туура эмес. Формат: +996 XXX XXX XXX',
  OTP_RESEND_TOO_EARLY: 'Кодду {seconds} секунддан кийин кайра сурай аласыз.',
  OTP_TOO_MANY_REQUESTS: 'Код өтө көп суралды. Кийинчерээк аракет кылыңыз.',
  OTP_DELIVERY_FAILED: 'Кодду жөнөтүү мүмкүн болгон жок. Башка жолун тандаңыз.',
  OTP_EXPIRED: 'Коддун мөөнөтү бүттү. Жаңы код сураңыз.',
  OTP_INVALID: 'Код туура эмес. Калган аракеттер: {attemptsLeft}',
  OTP_TOO_MANY_ATTEMPTS: 'Аракеттер өтө көп болду. Жаңы код сураңыз.',
  REFRESH_INVALID: 'Сессиянын мөөнөтү бүттү. Кайра кириңиз.',
  USER_BLOCKED: 'Аккаунт бөгөттөлгөн. Колдоо кызматына кайрылыңыз.',

  INVALID_FILE_KEY: 'Файл табылган жок же жеткиликсиз',
  UNSUPPORTED_FILE_TYPE: 'Бул файлдын түрү колдоого алынбайт',

  DRIVER_ROLE_REQUIRED: '«Айдоочу» режимине которулуңуз',
  CATEGORY_NOT_FOUND: 'Техника категориясы табылган жок',
  VEHICLE_NOT_FOUND: 'Унаа табылган жок',
  PLATE_ALREADY_REGISTERED: 'Мындай мамлекеттик номердеги унаа катталган',
  INVALID_PLATE: 'Мамлекеттик номер туура эмес',
  VEHICLE_SPEC_REQUIRED: 'Мүнөздөмөлөрдү толтуруңуз: {fields}',
  VEHICLE_UNDER_REVIEW: 'Унаа текшерүүдө — өзгөртүүгө болбойт',
  PHOTO_LIMIT_REACHED: '{max} сүрөттөн ашык жүктөөгө болбойт',
  PHOTO_NOT_FOUND: 'Сүрөт табылган жок',

  VERIFICATION_LOCKED: 'Документтер текшерүүдө же бекитилген — өзгөртүүгө болбойт',
  VERIFICATION_INCOMPLETE: 'Жетишпеген документтерди жана маалыматтарды жүктөңүз',
  NOTHING_TO_SUBMIT: 'Текшерүүгө жөнөтө турган маалымат жок',
  LICENSE_EXPIRED: 'Айдоочулук күбөлүктүн мөөнөтү бүткөн',
  DOCUMENT_TARGET_MISMATCH: 'Документ бул объектиге тиешелүү эмес',

  ADMIN_INVALID_CREDENTIALS: 'Email, сырсөз же 2FA коду туура эмес',

  LOCALITY_NOT_FOUND: 'Калктуу конуш табылган жок',

  DRIVER_NOT_VERIFIED: 'Айдоочунун документтерин текшерүүдөн өткөрүңүз',
  VEHICLE_NOT_APPROVED: 'Унаа текшерүүдөн өтө элек',
  VEHICLE_NOT_SUITABLE: 'Бул унаа бул бөлүмгө туура келбейт',
  CANNOT_DEAL_WITH_SELF: 'Өз жарыяңызга жооп берүүгө болбойт',

  INSUFFICIENT_BALANCE: 'Каражат жетишсиз: {required} сом керек, балансыңызда {balance} сом',
  BALANCE_TOO_LOW: 'Заказ алуу үчүн балансты {min} сомго чейин толуктаңыз же смена сатып алыңыз',
  SHIFT_NOT_AVAILABLE: 'Бул бөлүм үчүн смена сатылбайт',
  SHIFT_REQUIRED: 'Бул бөлүмдө заказ алуу үчүн смена сатып алыңыз',
  AMOUNT_OUT_OF_RANGE: 'Сумма {min} сомдон {max} сомго чейин болушу керек',
  PAYMENT_PROVIDER_UNAVAILABLE: 'Бул төлөм ыкмасы убактылуу жеткиликсиз',

  ROUTE_INVALID: 'Маршрутту текшериңиз: пункттар кайталанбашы керек, баа маршруттун аягына карай өсүшү керек',
  DEPARTURE_IN_PAST: 'Жөнөө убактысы өтүп кетти',
  NOT_ENOUGH_SEATS: 'Бош орун жетишсиз: {available} калды',
  PARCELS_NOT_ACCEPTED: 'Айдоочу бул сапарга посылка албайт',
  BOOKING_ALREADY_EXISTS: 'Бул сапарга арызыңыз бар',
  SEGMENT_NOT_ON_ROUTE: 'Сапар тандалган пункттар аркылуу өтпөйт',

  ORDER_NOT_AVAILABLE: 'Заказ мындан ары актуалдуу эмес',
  OFFER_NOT_AVAILABLE: 'Сунуш мындан ары жарактуу эмес',
  OFFER_ALREADY_SENT: 'Бул заказ боюнча сунуш жөнөттүңүз',
  PRICE_MUST_INCREASE: 'Жаңы баа азыркыдан жогору болушу керек',
  DRIVER_HAS_ACTIVE_ORDER: 'Адегенде учурдагы заказды бүтүрүңүз',

  EQUIPMENT_UNAVAILABLE: 'Техника азыр заказга жеткиликсиз',
  OUT_OF_SERVICE_AREA: 'Иш орду техниканы жеткирүү радиусунан тышкары ({radius} км)',
  REQUEST_ALREADY_EXISTS: 'Бул техникага арызыңыз бар',

  REVIEW_NOT_ALLOWED: 'Пикирди сапар же заказ аяктагандан кийин гана калтырууга болот',
  REVIEW_ALREADY_EXISTS: 'Пикир калтырдыңыз',
};

const dictionaries: Record<Locale, Record<ErrorCode, string>> = { ru, ky };

export function translateError(locale: Locale, code: ErrorCode, params: Record<string, string | number> = {}): string {
  const template = dictionaries[locale][code] ?? ru[code];
  return template.replace(/\{(\w+)\}/g, (_, key: string) => String(params[key] ?? `{${key}}`));
}
