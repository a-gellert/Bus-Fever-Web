# Тексты для карточки Яндекс Игр

Готовые тексты для черновика в [Консоли разработчика Яндекс Игр](https://games.yandex.ru/console) на пяти языках. Языки отсортированы по алфавиту (de, en, es, ru, tr), поля внутри каждого языка идут в порядке консоли, ключевые слова отсортированы по алфавиту.

Название включает слоган (до 50 символов). Лимиты полей сверены с [документацией Яндекс Игр](https://yandex.ru/dev/games/doc/ru/console/add-new-game/draft): название — до 50 символов, описание и «Как играть» — 100–1000, короткое описание — до 70, описание для поисковиков — 50–160, ключевые слова — до 100 строчными буквами через запятую.

## Общие настройки черновика

Эти поля в консоли не зависят от языка карточки:

| Поле | Значение |
|---|---|
| Платформы | Десктоп, Android, iOS |
| Ориентация экрана | Любая (игра поддерживает портрет и альбом) |
| Возрастной рейтинг | 0+ |
| Категории (не более двух) | Головоломки, Казуальные |
| Теги (до 20) | головоломка, парковка, автобусы, пассажиры, сортировка, казуальная игра, для детей |
| Языки карточки | de, en, es, ru, tr |
| Название | Deutsch: `Busfieber. Sortiere die Fahrgäste` · English: `Bus Fever. Sort the Passengers` · Español: `Fiebre del autobús. Ordena a los pasajeros` · Русский: `Автобусная лихорадка. Отсортируй пассажиров` · Türkçe: `Otobüs Ateşi. Yolcuları Sırala` — для каждого языка одно и то же на карточке, обложке, иконке и скриншотах; проверить уникальность в каталоге перед публикацией |

**Важно про «Языки игры» (сборка).** Модерация проверяет, что интерфейс игры переведён на все заявленные языки. Сейчас строки интерфейса захардкожены на английском (`modules/view/hud.lua`, `entities/level/level.script`), поэтому в поле «Языки игры» можно указывать только английский, пока UI не локализован. Тексты карточки на пяти языках можно заполнить уже сейчас — они от языков сборки не зависят.

**Ключевые слова.** По документации поле «Ключевые слова» находится в блоке «Общие параметры» (одно на игру, для поиска Яндекса). В консоль вставляйте русский набор; наборы для остальных языков даны ниже на случай, если поле станет языковым, или для метаданных.

## Сводка по лимитам

| Язык | Название (≤50) | Описание (100–1000) | Короткое (≤70) | Как играть (100–1000) | SEO (50–160) | Ключевые слова (≤100) |
|---|---|---|---|---|---|---|
| Deutsch | 33/50 | 974/1000 | 60/70 | 957/1000 | 136/160 | 81/100 |
| English | 30/50 | 904/1000 | 65/70 | 855/1000 | 117/160 | 94/100 |
| Español | 42/50 | 980/1000 | 66/70 | 944/1000 | 137/160 | 99/100 |
| Русский | 43/50 | 962/1000 | 67/70 | 878/1000 | 136/160 | 94/100 |
| Türkçe | 30/50 | 909/1000 | 54/70 | 826/1000 | 121/160 | 95/100 |

## Deutsch (de)

### Название (33/50)

```text
Busfieber. Sortiere die Fahrgäste
```

### Описание (974/1000)

```text
Busfieber ist ein farbenfrohes Rätselspiel rund um volle Parkplätze und bunte Fahrgäste. Tippe auf einen Bus mit freier Ausfahrt: Er fährt zur Haltestelle, und Fahrgäste in seiner Farbe nehmen Platz. Ein voller Bus fährt ab und gibt seinen Parkplatz frei — lass die Haltestelle nur nicht mit den falschen Farben volllaufen!

Das erwartet dich:
• Eine endlose Kampagne mit immer kniffligeren Leveln
• Lange Busse mit 16 und 40 Plätzen, Limousinen, Garagen mit Förderband und versteckte Farben
• Absperrungen und Busse, die sich nach jeder Abfahrt eines anderen Busses um 90° drehen
• Booster: VIP schickt jeden Bus trotz Blockade, Sortieren stellt Fahrgäste mit Sitzplatz nach vorn, Mischen tauscht die Farben geparkter Busse
• Münzen für geschaffte Level, zusätzliche Parkplätze und Booster-Nachschub
• Hoch- und Querformat, Maus- und Touchsteuerung, abschaltbarer Ton

Jedes Level ist ohne Booster lösbar. Spiele online am Computer oder Smartphone — Level 1 startet sofort!
```

### Короткое описание (60/70)

```text
Buntes Bus-Parkrätsel: Räume den Weg frei und lade alle ein!
```

### Как играть (957/1000)

```text
Ziel: Bringe alle Fahrgäste von der Haltestelle in den richtigen Bus.
1. Tippe auf einen Bus mit freier Ausfahrt. Blockieren ihn ein anderer Bus, eine Garage oder eine Absperrung, bleibt er stehen.
2. Der Bus fährt zur Haltestelle, und Fahrgäste seiner Farbe nehmen die freien Plätze ein.
3. Ein voller Bus fährt ab und gibt seinen Parkplatz frei. Hat der nächste Fahrgast in der Schlange eine andere Farbe, wartet der Bus auf seinem Platz.
4. Sind alle Plätze belegt und kein Bus kann mehr wegfahren, ist das Level vorbei. Starte neu, schalte einen Extra-Platz frei oder nutze einen Booster.

Booster:
• VIP — schickt jeden Bus zur Haltestelle, selbst einen blockierten.
• Sortieren — holt Fahrgäste, die schon einen Sitzplatz haben, nach vorn in die Schlange.
• Mischen — tauscht die Farben geparkter Busse.

Münzen aus geschafften Leveln gibst du für Booster und Extra-Plätze aus. Jedes Level ist auch ohne Booster lösbar. Steuerung: ein Tipp oder Klick.
```

### Описание для поисковиков (136/160)

```text
Bus-Parkrätsel online spielen: Schicke freie Busse zur Haltestelle, bringe bunte Fahrgäste unter und schaffe jedes Level. Jetzt spielen!
```

### Ключевые слова (81/100)

```text
bus spiel, busfieber, busrätsel, casual spiel, logikspiel, sortiere die fahrgäste
```

## English (en)

### Название (30/50)

```text
Bus Fever. Sort the Passengers
```

### Описание (904/1000)

```text
Bus Fever is a bright puzzle game about packed parking lots and colorful passengers. Tap a bus with a clear way out: it drives to the stop and passengers of its color hop aboard. A full bus leaves and frees a parking slot — just don't let the stop fill up with the wrong colors!

What's inside:
• An endless campaign with levels that keep getting trickier
• Long 16- and 40-seat party buses, limousines, garages with conveyor belts and hidden colors
• Barriers and switching buses that turn 90° every time another bus leaves
• Boosters: VIP sends any bus even when blocked, Sort moves seated passengers to the front, Mix shuffles colors of parked buses
• Coins for completed levels, extra parking slots and booster refills
• Portrait and landscape modes, mouse and touch controls, optional sound

Every level can be solved without boosters. Play online on desktop or mobile — level one starts right away!
```

### Короткое описание (65/70)

```text
A colorful bus parking puzzle: clear the lot and fill every seat!
```

### Как играть (855/1000)

```text
Goal: get every passenger from the stop onto the right bus.
1. Tap a bus whose way out is clear. If another bus, a garage or a barrier blocks it, it won't move.
2. The bus drives to the stop and passengers of its color take the free seats.
3. A full bus leaves and frees a parking slot. If the next passenger in line has a different color, the bus waits in its slot.
4. If all slots are full and no bus can leave, the level is over. Restart it, unlock an extra slot or use a booster to keep going.

Boosters:
• VIP — sends any bus, even a blocked one, straight to the stop.
• Sort — moves passengers who already have a seat to the front of the queue.
• Mix — shuffles colors between parked buses.

Coins earned for each level can be spent on boosters and extra slots. Every level is solvable without boosters. One tap or click is all the control you need.
```

### Описание для поисковиков (117/160)

```text
Bus parking puzzle game online: tap clear buses, match colorful passengers to their seats and clear levels. Play now!
```

### Ключевые слова (94/100)

```text
bus fever, bus game, bus puzzle, casual game, color match, parking puzzle, sort the passengers
```

## Español (es)

### Название (42/50)

```text
Fiebre del autobús. Ordena a los pasajeros
```

### Описание (980/1000)

```text
Fiebre del autobús es un colorido rompecabezas con estacionamientos llenos de autobuses y pasajeros de colores. Toca un autobús con la salida libre: llegará a la parada y los pasajeros de su color se sentarán. Al llenarse, el autobús se marcha y libera su plaza. ¡Que la parada no se llene de colores equivocados!

Esto te espera:
• Una campaña sin fin con niveles más difíciles
• Autobuses de 16 y 40 asientos, limusinas, garajes con cinta transportadora y colores ocultos
• Barreras y autobuses que giran 90° cada vez que sale otro autobús
• Potenciadores: VIP envía cualquier autobús aunque esté bloqueado, Ordenar adelanta a los pasajeros que ya tienen asiento y Mezclar cambia de color los autobuses estacionados
• Monedas por superar niveles, plazas extra y recargas de potenciadores
• Modo vertical y horizontal, controles con mouse y táctil, sonido opcional

Todos los niveles se resuelven sin potenciadores. Juega online en tu computadora o móvil: ¡el nivel 1 empieza ya!
```

### Короткое описание (66/70)

```text
Rompecabezas de autobuses: despeja el camino y llena cada asiento!
```

### Как играть (944/1000)

```text
Objetivo: llevar a todos los pasajeros de la parada al autobús correcto.
1. Toca un autobús que tenga la salida libre. Si lo bloquean otro autobús, un garaje o una barrera, no se moverá.
2. El autobús llega a la parada y los pasajeros de su color ocupan los asientos libres.
3. Cuando se llena, se marcha y libera su plaza. Si el siguiente pasajero de la fila es de otro color, el autobús espera en su sitio.
4. Si todas las plazas están ocupadas y ningún autobús puede salir, el nivel termina. Reinícialo, desbloquea una plaza extra o usa un potenciador.

Potenciadores:
• VIP: envía cualquier autobús a la parada, incluso uno bloqueado.
• Ordenar: pone al frente de la fila a los pasajeros que ya tienen asiento.
• Mezclar: cambia los colores de los autobuses estacionados.

Las monedas que ganas en cada nivel sirven para potenciadores y plazas extra. Todos los niveles se pueden superar sin potenciadores. Solo necesitas un toque o un clic.
```

### Описание для поисковиков (137/160)

```text
Rompecabezas de autobuses online: toca los autobuses con salida libre, coloca a los pasajeros por colores y supera cada nivel. ¡Juega ya!
```

### Ключевые слова (99/100)

```text
autobuses, fiebre del autobús, juego casual, ordena a los pasajeros, pasajeros, puzle, rompecabezas
```

## Русский (ru)

### Название (43/50)

```text
Автобусная лихорадка. Отсортируй пассажиров
```

### Описание (962/1000)

```text
Автобусная лихорадка — яркая головоломка о парковке автобусов и пассажирах. Нажимайте на автобус, которому ничто не мешает выехать: он подъедет к остановке, и пассажиры его цвета займут места. Полный автобус уедет и освободит место на стоянке. Не дайте остановке заполниться автобусами неподходящих цветов!

Что вас ждёт:
• бесконечная кампания, где уровни становятся всё сложнее;
• длинные автобусы на 16 и 40 мест, лимузины, гаражи с лентами и скрытые цвета;
• барьеры и автобусы, которые поворачиваются на 90° после каждого выезда другой машины;
• бонусы VIP, «Сортировка» и «Микс»: отправляйте даже заблокированный автобус, отсортируйте пассажиров и меняйте цвета автобусов на стоянке;
• монеты за пройденные уровни, дополнительные места и пополнение бонусов;
• портретная и альбомная ориентация, управление мышью и касанием, отключаемый звук.

Каждый уровень проходится без бонусов. Играйте онлайн на компьютере или телефоне — первый уровень стартует сразу!
```

### Короткое описание (67/70)

```text
Головоломка с автобусами: освобождай парковку и развози пассажиров!
```

### Как играть (878/1000)

```text
Цель — развезти всех пассажиров с остановки.
1. Нажмите на автобус, у которого свободен путь. Если его перекрывает другой автобус, гараж или барьер, он не поедет.
2. Автобус подъедет к остановке, и пассажиры его цвета начнут занимать места.
3. Заполненный автобус уезжает и освобождает место на стоянке. Если следующий пассажир в очереди другого цвета, автобус ждёт на месте.
4. Если все места заняты, а уехать никто не может, уровень провален. Перезапустите его, откройте дополнительное место или воспользуйтесь бонусом.

Бонусы:
• VIP — отправляет любой автобус, даже заблокированный.
• «Сортировка» — отсортируй пассажиров: вперёд пойдут те, для кого уже есть места.
• «Микс» — меняет цвета припаркованных автобусов.

За каждый уровень дают монеты: их можно тратить на бонусы и дополнительные места. Все уровни проходимы без бонусов. Управление — одно касание или клик мышью.
```

### Описание для поисковиков (136/160)

```text
Головоломка с автобусами и пассажирами: освобождайте парковку, развозите пассажиров по цветам и открывайте новые уровни. Играйте онлайн!
```

### Ключевые слова (94/100)

```text
автобусная лихорадка, головоломка, казуальная игра, отсортируй пассажиров, парковка, пассажиры
```

## Türkçe (tr)

### Название (30/50)

```text
Otobüs Ateşi. Yolcuları Sırala
```

### Описание (909/1000)

```text
Otobüs Ateşi, kalabalık otoparklar ve renkli yolcularla dolu parlak bir bulmaca oyunu. Yolu açık olan otobüse dokun: durağa gelir ve onun rengindeki yolcular koltuklara yerleşir. Dolan otobüs ayrılıp park yerini boşaltır — yeter ki durak yanlış renklerle dolmasın!

Neler var:
• Giderek zorlaşan sonsuz bir seviye kampanyası
• 16 ve 40 kişilik uzun otobüsler, limuzinler, konveyör bantlı garajlar ve gizli renkler
• Bariyerler ve başka bir otobüs her ayrıldığında 90° dönen otobüsler
• Bonuslar: VIP engellenmiş olsa bile herhangi bir otobüsü gönderir, Sırala koltuğu olan yolcuları öne alır, Karıştır park halindeki otobüslerin renklerini değiştirir
• Seviye başına altın ödülü, ekstra park yerleri ve bonus yenileme
• Dikey ve yatay ekran, fare ve dokunmatik kontrol, kapatılabilir ses

Her seviye bonus kullanmadan çözülebilir. Bilgisayarda veya telefonda tarayıcıdan hemen oyna — ilk seviye anında başlar!
```

### Короткое описание (54/70)

```text
Otobüsleri çıkar, yolcuları renklerine göre yerleştir!
```

### Как играть (826/1000)

```text
Amaç: duraktaki tüm yolcuları doğru otobüslere bindirmek.
1. Çıkış yolu açık olan bir otobüse dokun. Önünde başka bir otobüs, garaj veya bariyer varsa hareket etmez.
2. Otobüs durağa gelir ve onun rengindeki yolcular boş koltuklara biner.
3. Dolan otobüs ayrılır ve park yerini boşaltır. Sıradaki yolcu farklı renkteyse otobüs yerinde bekler.
4. Tüm yerler dolduysa ve hiçbir otobüs çıkamıyorsa seviye biter. Yeniden başlat, ekstra yer aç veya bir bonus kullan.

Bonuslar:
• VIP — engellenmiş olsa bile herhangi bir otobüsü durağa gönderir.
• Sırala — koltuğu olan yolcuları sıranın önüne alır.
• Karıştır — park halindeki otobüslerin renklerini karıştırır.

Her seviyeden kazanılan altını bonuslara ve ekstra park yerlerine harcayabilirsin. Tüm seviyeler bonus olmadan da çözülebilir. Kontrol tek dokunuş veya fare tıklaması!
```

### Описание для поисковиков (121/160)

```text
Otobüs park bulmacası: yolu açık otobüsleri gönder, yolcuları renklerine göre eşleştir ve seviyeleri tamamla. Hemen oyna!
```

### Ключевые слова (95/100)

```text
otobüs ateşi, otobüs bulmacası, otobüs oyunu, park bulmacası, renk eşleştirme, yolcuları sırala
```

## Чек-лист перед публикацией

- [ ] Название для каждого языка (`Busfieber. Sortiere die Fahrgäste`, `Bus Fever. Sort the Passengers`, `Fiebre del autobús. Ordena a los pasajeros`, `Автобусная лихорадка. Отсортируй пассажиров`, `Otobüs Ateşi. Yolcuları Sırala`) совпадает на обложке, иконке и скриншотах и не занято в каталоге.
- [ ] Иконка 512×512 PNG, обложка 800×470 PNG, минимум 2 скриншота для десктопа (16:9) и минимум 2 для мобильных (9:16 или 16:9).
- [ ] Горизонтальное видео геймплея (16:9, MP4, до 28 с) — обязательное поле.
- [ ] Языки карточки: de, en, es, ru, tr. Языки игры в сборке: только реально переведённые (см. примечание выше).
- [ ] Возрастной рейтинг 0+, категории «Головоломки» и «Казуальные».
