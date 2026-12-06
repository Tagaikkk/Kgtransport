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
};

const dictionaries: Record<Locale, Record<ErrorCode, string>> = { ru, ky };

export function translateError(locale: Locale, code: ErrorCode, params: Record<string, string | number> = {}): string {
  const template = dictionaries[locale][code] ?? ru[code];
  return template.replace(/\{(\w+)\}/g, (_, key: string) => String(params[key] ?? `{${key}}`));
}
