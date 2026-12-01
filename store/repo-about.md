# Метаданные репозитория и релиза

Служебный файл: то, что нельзя положить в README, но нужно вписать руками в интерфейсе GitHub.

## About (описание репозитория)

Короткое, до 350 символов:

```
Firefox extension: exports a MAX (web.max.ru) chat with all messages, photos and files into a single offline HTML archive. Free, no limits on chat size.
```

## Topics

```
firefox-extension
webextension
max
messenger
archive
export
offline-first
```

## Описание релиза v1.2.2

```
Первая публичная версия. Одобрена Mozilla 1 декабря 2026 года и доступна в каталоге:
https://addons.mozilla.org/ru/firefox/addon/архивация-чатов-в-max/

- Собирает переписку MAX (web.max.ru) целиком: сообщения, авторов, время, реакции, фото, видео и файлы.
- Автопрокрутка до начала доступной истории; данные объединяются из перехвата сети и из разметки страницы.
- Архив: chat.html с поиском и фильтрами + папка files/ + data/messages.json.
- Бесплатно, без ограничений на число сообщений. Требуется Firefox 142+, десктоп.

Файл: max-chat-archiver-1.2.2-signed.xpi (подписан Mozilla, лежит в dist/ локально).
```

## Что приложить к релизу

`dist\max-chat-archiver-1.2.2-signed.xpi` — официальная подписанная сборка, скачанная с AMO.

Не прикладывайте `dist\max-chat-archiver-1.2.2.xpi` из `npm run build`: он не подписан, и обычный Firefox откажется его устанавливать.

## Скриншоты для карточки AMO и README

- `docs/archive-preview.png` — готовый архив (уже в репозитории).
- Панель расширения на странице MAX — снять на своём аккаунте: иконка на панели → «1. Вся история» → «2. Собрать архив». Перед публикацией скриншота уберите из кадра чужие имена и сообщения.
