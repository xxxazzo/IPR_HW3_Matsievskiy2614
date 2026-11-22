## Этап 1: один контейнер
Команды:
```sh
docker build -t hw3-counter:1 .
docker run -d --name hw3-counter \
  -p 127.0.0.1:8080:8000 \
  -e 'GREETING=Good morning! Oh, and in case I don’t see ya, good afternoon, good evening, and good night!' \
  hw3-counter:1
curl -fsS -w '\n' http://127.0.0.1:8080/
curl -fsS -w '\n' -X POST http://127.0.0.1:8080/increment
curl -fsS -w '\n' http://127.0.0.1:8080/
docker logs hw3-counter
docker stop hw3-counter
```
Вывод `docker logs hw3-counter`:
```text
2026-11-22 08:34:02,028 listening port=8000 storage=sqlite
2026-11-22 08:34:16,251 http 172.17.0.1 "GET / HTTP/1.1" 200 -
2026-11-22 08:34:40,312 http 172.17.0.1 "POST /increment HTTP/1.1" 200 -
2026-11-22 08:35:10,038 http 172.17.0.1 "GET / HTTP/1.1" 200 -
```
Итого: счётчик изменился в порядке 0 -> 1 -> 1(что и требовалось), во всех трёх ответах curl'ов были приветствия
## Этап 2: Compose и данные
Порт приложения(APP_PORT) и его приветсиве(GREETING) можно настраивать через .env(образец - .env.example)
Проверено с SQLite, пока без редиса
Команды:
```sh
docker compose up -d --build
curl -fsS -w '\n' http://127.0.0.1:8080/
docker compose ps -q app
curl -fsS -w '\n' -X POST http://127.0.0.1:8080/increment
docker compose down
docker compose up -d
docker compose ps -q app
curl -fsS -w '\n' http://127.0.0.1:8080/
```
Ответы curl'ов и id контейнеров(в порядке команд выше):
```text
{"greeting": "Welcome to the real world.", "count": 0, "hostname": "b79f64fed2d3", "storage": "sqlite"}
b79f64fed2d32624087565c0ffd4cf4cb01c6f091a41bcd01bdb6866649cd3e1
{"greeting": "Welcome to the real world.", "count": 1, "hostname": "b79f64fed2d3", "storage": "sqlite"}
ed19034e79c345a5a661e873dd19327f3fac757918f2592e15a52d6e381e38f0
{"greeting": "Welcome to the real world.", "count": 1, "hostname": "ed19034e79c3", "storage": "sqlite"}
```
Итого: id контейнера изменился(из-за пересоздания), при этом счётчик сохранился в базе
## Этап 3: отдельное хранилище
Команды:
```sh
docker compose up -d --build --wait
curl -fsS -w '\n' http://127.0.0.1:8080/
curl -fsS -w '\n' -X POST http://127.0.0.1:8080/increment
curl -fsS -w '\n' -X POST http://127.0.0.1:8080/increment
docker compose down
docker compose up -d --wait
curl -fsS -w '\n' http://127.0.0.1:8080/
```
Выводы curl'ов(в порядке команд выше):
```text
{"greeting": "Welcome to the real world.", "count": 0, "hostname": "07537aac6ee9", "storage": "redis"}
{"greeting": "Welcome to the real world.", "count": 1, "hostname": "07537aac6ee9", "storage": "redis"}
{"greeting": "Welcome to the real world.", "count": 2, "hostname": "07537aac6ee9", "storage": "redis"}
{"greeting": "Welcome to the real world.", "count": 2, "hostname": "5f21ec334249", "storage": "redis"}
```
Команды после остановки редиса(+id контейнера до) и после его старта:
```sh
docker compose ps -q app
docker compose stop redis
curl -sS -w '\nHTTP %{http_code}\n' http://127.0.0.1:8080/healthz
curl -sS -w '\nHTTP %{http_code}\n' http://127.0.0.1:8080/readyz
curl -sS -w '\nHTTP %{http_code}\n' -X POST http://127.0.0.1:8080/increment
docker compose start redis
curl -fsS -w '\n' http://127.0.0.1:8080/readyz
docker compose ps -q app
curl -fsS -w '\n' http://127.0.0.1:8080/
curl -fsS -w '\n' -X POST http://127.0.0.1:8080/increment
```
Выводы curl'ов и id контейнеров(в порядке команд выше):
```text
5f21ec334249db3f81755079ef3aa4cbf5892d1046445b78604d74f40f90ade5
{"status": "alive"}
HTTP 200
{"error": "storage_unavailable"}
HTTP 503
{"error": "storage_unavailable"}
HTTP 503
{"status": "ready", "storage": "redis"}
5f21ec334249db3f81755079ef3aa4cbf5892d1046445b78604d74f40f90ade5
{"greeting": "Welcome to the real world.", "count": 2, "hostname": "5f21ec334249", "storage": "redis"}
{"greeting": "Welcome to the real world.", "count": 3, "hostname": "5f21ec334249", "storage": "redis"}
```
Итого:
* После пересоздания контейнеров счётчик сохранил значение 2
* При остановке редиса healthz вернуло 200, а readyz и POST /increment - 503
* После запуска редиса приложение получило доступ к данным без перезапуска
