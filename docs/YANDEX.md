# Автобусная лихорадка — тексты карточки для Яндекс Игр

Готовые тексты для полей «Страница игры» в [Консоли разработчика Яндекс Игр](https://games.yandex.ru/console) на 5 языках: русский, английский, турецкий, немецкий и испанский. Источник данных — `docs/yandex_games.json`. Языки отсортированы по алфавиту (de, en, es, ru, tr), поля внутри языка идут в порядке консоли, ключевые слова отсортированы по алфавиту.

## Автозаполнение карточки

Для автоматического переноса текстов в черновик Консоли подготовлены файлы `docs/yandex_autofill/store-listing-<lang>.json` (собираются командой `node tools/gen_yandex_store.js`). Они совместимы со скриптом [Nioris/yg-autofill](https://github.com/Nioris/yg-autofill):

1. Откройте черновик игры в Консоли Яндекс Игр на вкладке **Страница игры**.
2. Откройте DevTools → **Console**, вставьте содержимое `docs/yandex_autofill/yg-autofill.js` (пропатченная копия YG Autofill v12.0-cafe.3 из [Nioris/yg-autofill](https://github.com/Nioris/yg-autofill), поддерживает новые подписи полей, меню «Ещё», Gravity UI-попапы и пропуск пустых доп. полей).
3. В появившейся панели нажмите **«Загрузить store-listing-*.json»** и выберите все 5 файлов из `docs/yandex_autofill/`: `de`, `en`, `es`, `ru`, `tr`.
4. «Категории» и «Теги» лучше оставить выключенными (в JSON их нет). Переключатель «Ключевые слова» можно включить — скрипт заполнит общее поле из русского файла; по умолчанию он выключен.
5. Нажмите **«Проверить поля страницы»**, затем **«Заполнить все языки»**.
6. Проверьте журнал и форму и сохраните черновик вручную — скрипт не нажимает «Сохранить» и не отправляет игру на модерацию.

Подробнее — в [docs/yandex_autofill/README.md](yandex_autofill/README.md). YG Autofill — сторонний инструмент, исполняемый в DevTools с правами страницы; берите его только из официального репозитория.

## Скриншоты для карточки

Все кадры сняты в самой игре, PNG 1080×1920 и 1920×1080.

**Универсальные, без букв и цифр** — `docs/store/screenshots/universal/`, по 5 штук каждого размера. Подходят для любого языка:

1. `01_park.png` — парк, очередь сердцем;
2. `02_beach.png` — пляж, стоянка ёлочкой;
3. `03_sakura.png` — сад сакуры, автобусы кругами;
4. `04_candy.png` — сладкая страна;
5. `05_night.png` — ночной город.

**С интерфейсом на языке карточки** — `docs/store/screenshots/<lang>/` для `de`, `en`, `es`, `ru`, `tr`, по 4 штуки каждого размера:

1. `01_start.png` — уровень 4, начало;
2. `02_gameplay.png` — уровень 28 в динамике, пассажиры садятся;
3. `03_booster.png` — уровень 13, окно нового бонуса «Микс»;
4. `04_late.png` — уровень 37, ночной город.

Переснять после изменений:

```sh
python tools/build.py --debug
node tools/web_screenshots.js dist/debug docs/store/screenshots
```

Автобусы на кадре могут наехать друг на друга. Тогда снять серию с `--burst=5` в другую папку и выбрать удачный кадр.

## Лимиты полей (Консоль Яндекс Игр)

| Поле | Требование | Как проверено |
|---|---|---|
| Название | до 50 символов, с заглавной буквы, без CAPS и слов «free»/«бесплатно» | 30–43 символов; к названию добавлен локализованный слоган «Отсортируй пассажиров» и его переводы. Название в карточке должно совпадать с названием на обложке, в промо и в игре (п. 5.1.3) |
| Короткое описание | до 70 символов, с заглавной буквы, без названия игры, слов «бесплатная»/«на русском языке» и кавычек вокруг всего текста | 54–67 символов |
| Описание для поисковиков | 50–160 символов, начинается с ключевого слова, есть выгода и призыв к действию, заканчивается `.` или `!`, без символов `( = / \ + _` | 117–137 символов |
| Описание | 100–1000 символов | 863–996 символов |
| Как играть | 100–1000 символов | 895–982 символов |
| Ключевые слова | до 100 символов, только строчные, через запятую | 81–99 символов |

Тексты описывают актуальную игру для браузера Яндекс Игр: парковочная головоломка с автобусами и пассажирами, бесконечная кампания, автобусы на 16 и 40 мест, лимузины, гаражи, скрытые цвета, барьеры, автобусы, которые разворачиваются после чужого выезда, восемь мест, бонусы VIP / «Сортировка» / «Микс», монеты и дополнительные места. Упоминаний скачивания и установки нет — игра запускается в браузере.

Название локализовано и включает слоган: «Автобусная лихорадка. Отсортируй пассажиров», «Bus Fever. Sort the Passengers», «Otobüs Ateşi. Yolcuları Sırala», «Busfieber. Sortiere die Fahrgäste», «Fiebre del autobús. Ordena a los pasajeros». В «Описании» и «Как играть» оно везде используется полностью, в кавычках, без сокращения. В «Коротком описании» и «Описании для SEO» название намеренно не дублируется — этого требуют правила Яндекс Игр для этих полей. По п. 5.1.3 название в карточке должно совпадать с названием на обложке, в промо-материалах и в игре — при смене названия обновите обложку и при необходимости экран/название в игре.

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

**Языки игры (сборка).** Интерфейс игры переведён на те же 5 языков (en, ru, tr, de, es): строки в `modules/view/i18n.lua`, шрифт Nunito Black (OFL, `assets/fonts/LICENSE-Nunito.txt`) с кириллицей и турецкими символами. Язык определяется через Playgama Bridge (`platform.language`), запасной вариант — язык устройства; для отладки и скриншотов есть переопределение `bus.lang=ru`. В поле «Языки игры» можно указывать en, ru, tr, de, es.

**Ключевые слова.** По документации поле «Ключевые слова» находится в блоке «Общие параметры» (одно на игру, для поиска Яндекса). В консоль вставляйте русский набор; наборы для остальных языков даны ниже на случай, если поле станет языковым, или для метаданных.

## Сводка по длинам

| Язык | Название (≤50) | Короткое (≤70) | SEO (50–160) | Описание (100–1000) | Как играть (100–1000) | Ключевые слова (≤100) |
|---|---|---|---|---|---|
| Deutsch (de) | 33/50 | 60/70 | 136/160 | 956/1000 | 971/1000 | 81/100 |
| English (en) | 30/50 | 65/70 | 117/160 | 919/1000 | 902/1000 | 94/100 |
| Español (es) | 42/50 | 66/70 | 137/160 | 996/1000 | 982/1000 | 99/100 |
| Русский (ru) | 43/50 | 67/70 | 136/160 | 936/1000 | 932/1000 | 94/100 |
| Türkçe (tr) | 30/50 | 54/70 | 121/160 | 863/1000 | 895/1000 | 95/100 |

---

## Deutsch (de)

### Название (33/50)

```text
Busfieber. Sortiere die Fahrgäste
```

### Описание (956/1000)

```text
In "Busfieber. Sortiere die Fahrgäste" haben sich die Busse gegenseitig zugeparkt, und an der Haltestelle wartet schon eine bunte Schlange.

Tippe auf einen Bus, der freie Fahrt hat. Er hält an der Haltestelle, und Fahrgäste seiner Farbe springen hinein. Ein voller Bus fährt ab und macht seinen Platz frei. Plätze sind knapp: Stehen dort die falschen Farben, geht es nicht weiter.

Geparkt wird im Kreis, im Fischgrätmuster, als Herz, als Stern und in rund zwanzig weiteren Formen. Später kommen Busse mit 40 Plätzen, Limousinen, Garagen mit Ersatzbussen, Busse in unbekannter Farbe, Zäune und Busse, die nach jeder Abfahrt wenden.

Alle fünf Level wechselt der Ort: Park, Strand, Herbstwald, Kirschgarten, Wüste, Winterdorf, Zuckerland, Stadt bei Nacht.

Festgefahren? VIP holt auch einen blockierten Bus heraus. Sortieren lässt die vor, deren Bus schon wartet. Mischen tauscht die Farben auf dem Parkplatz. Jedes Level ist auch ohne Booster zu schaffen.
```

### Короткое описание (60/70)

```text
Buntes Bus-Parkrätsel: Räume den Weg frei und lade alle ein!
```

### Как играть (971/1000)

```text
In "Busfieber. Sortiere die Fahrgäste": Bringe alle Fahrgäste von der Haltestelle in den richtigen Bus.

1. Tippe auf einen Bus mit freier Ausfahrt. Blockieren ihn ein anderer Bus, eine Garage oder eine Absperrung, bleibt er stehen.
2. Der Bus fährt zur Haltestelle, und Fahrgäste seiner Farbe nehmen die freien Plätze ein.
3. Ein voller Bus fährt ab und gibt seinen Platz frei. Hat der nächste Fahrgast in der Schlange eine andere Farbe, wartet der Bus.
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

---

## English (en)

### Название (30/50)

```text
Bus Fever. Sort the Passengers
```

### Описание (919/1000)

```text
In "Bus Fever. Sort the Passengers" the buses have boxed each other in, and a line of colorful passengers is already waiting at the stop.

Tap a bus with a clear way out. It pulls up at the stop, and passengers of its color jump in. A full bus drives off and frees its spot. Spots are few: fill them with the wrong colors and the line stops moving.

Parking lots come in circles, herringbones, hearts, stars and about twenty more shapes. Later you will meet 40-seat buses, limousines, garages with spare buses, buses of an unknown color, fences, and buses that turn around every time another one leaves.

The place changes every five levels: park, beach, autumn forest, blossom garden, desert, snowy town, candy land, night city.

Stuck? VIP takes out any bus, even a blocked one. Sort brings forward the passengers whose bus is waiting. Mix shuffles the colors on the lot. You can also finish every level without them.
```

### Короткое описание (65/70)

```text
A colorful bus parking puzzle: clear the lot and fill every seat!
```

### Как играть (902/1000)

```text
In "Bus Fever. Sort the Passengers", the goal is to get every passenger from the stop onto the right bus.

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

---

## Español (es)

### Название (42/50)

```text
Fiebre del autobús. Ordena a los pasajeros
```

### Описание (996/1000)

```text
En "Fiebre del autobús. Ordena a los pasajeros" los autobuses se han cerrado el paso unos a otros y en la parada ya espera una fila de colores.

Toca un autobús que tenga la salida libre. Llega a la parada y suben los pasajeros de su color. Cuando se llena, se va y deja su plaza. Hay pocas plazas: si las ocupas con otros colores, la fila se para.

Los autobuses aparcan en círculo, en espiga, en forma de corazón, de estrella y de unas veinte figuras más. Luego llegan los de 40 asientos, limusinas, garajes con autobuses de reserva, autobuses de color desconocido, vallas y otros que dan media vuelta cada vez que sale uno.

Cada cinco niveles cambia el lugar: parque, playa, bosque de otoño, jardín de cerezos, desierto, pueblo nevado, país de los dulces, ciudad de noche.

¿Sin salida? VIP saca cualquier autobús, aunque esté bloqueado. Ordenar adelanta a quienes ya tienen su autobús en la parada. Mezclar cambia los colores del aparcamiento. Todos los niveles se pueden superar sin ayudas.
```

### Короткое описание (66/70)

```text
Rompecabezas de autobuses: despeja el camino y llena cada asiento!
```

### Как играть (982/1000)

```text
En "Fiebre del autobús. Ordena a los pasajeros", el objetivo es llevar a todos los pasajeros de la parada al autobús correcto.

1. Toca un autobús que tenga la salida libre. Si lo bloquean otro autobús, un garaje o una barrera, no se moverá.
2. El autobús llega a la parada y los pasajeros de su color ocupan los asientos libres.
3. Cuando se llena, se marcha y libera su plaza. Si el siguiente pasajero de la fila es de otro color, el autobús espera en su sitio.
4. Si todas las plazas están ocupadas y ningún autobús puede salir, el nivel termina. Reinícialo, desbloquea una plaza extra o usa un potenciador.

Potenciadores:
• VIP: envía cualquier autobús a la parada, incluso uno bloqueado.
• Ordenar: pone al frente de la fila a los pasajeros que ya tienen asiento.
• Mezclar: cambia los colores de los autobuses estacionados.

Las monedas de cada nivel sirven para potenciadores y plazas extra. Todos los niveles se superan sin potenciadores. Solo necesitas un toque o un clic.
```

### Описание для поисковиков (137/160)

```text
Rompecabezas de autobuses online: toca los autobuses con salida libre, coloca a los pasajeros por colores y supera cada nivel. ¡Juega ya!
```

### Ключевые слова (99/100)

```text
autobuses, fiebre del autobús, juego casual, ordena a los pasajeros, pasajeros, puzle, rompecabezas
```

---

## Русский (ru)

### Название (43/50)

```text
Автобусная лихорадка. Отсортируй пассажиров
```

### Описание (936/1000)

```text
В игре "Автобусная лихорадка. Отсортируй пассажиров" автобусы заперли друг друга на стоянке, а к остановке уже тянется разноцветная очередь.

Нажмите на автобус, которому ничто не мешает выехать. Он встанет на остановку, и в него запрыгнут пассажиры того же цвета. Полный автобус уезжает и освобождает место. Мест мало: займёте их не теми цветами, и очередь встанет.

Стоянки выложены кругами, ёлочкой, сердцем, звездой и ещё в двух десятках форм. Дальше встретятся автобусы на 40 мест, лимузины, гаражи с запасными машинами, автобусы неизвестного цвета, заборы и автобусы, которые разворачиваются после каждого чужого выезда.

Каждые пять уровней меняется место: парк, пляж, осенний лес, сад сакуры, пустыня, зимний городок, сладкая страна, ночной город.

Застряли? VIP вывезет даже запертый автобус, «Сортировка» поставит вперёд тех, кого уже ждёт автобус, «Микс» перемешает цвета на стоянке. Любой уровень можно пройти и без бонусов.
```

### Короткое описание (67/70)

```text
Головоломка с автобусами: освобождай парковку и развози пассажиров!
```

### Как играть (932/1000)

```text
В игре "Автобусная лихорадка. Отсортируй пассажиров" цель — развезти всех пассажиров с остановки.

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

---

## Türkçe (tr)

### Название (30/50)

```text
Otobüs Ateşi. Yolcuları Sırala
```

### Описание (863/1000)

```text
"Otobüs Ateşi. Yolcuları Sırala" oyununda otobüsler otoparkta birbirinin yolunu kapatmış, durakta ise renkli bir kuyruk bekliyor.

Yolu açık olan otobüse dokunun. Durağa yanaşır, aynı renkteki yolcular içine atlar. Dolan otobüs gider ve yerini boşaltır. Yer az: durağı yanlış renklerle doldurursanız kuyruk ilerlemez.

Otoparklar daire, balıksırtı, kalp, yıldız ve yirmi kadar başka şekilde dizilir. İlerledikçe 40 kişilik otobüsler, limuzinler, yedek otobüslü garajlar, rengi gizli otobüsler, çitler ve her çıkıştan sonra geri dönen otobüsler gelir.

Her beş seviyede bir yer değişir: park, plaj, sonbahar ormanı, sakura bahçesi, çöl, karlı kasaba, şeker ülkesi, gece şehri.

Takıldınız mı? VIP, yolu kapalı otobüsü bile çıkarır. Sırala, otobüsü bekleyen yolcuları öne alır. Karıştır, otoparktaki renkleri karıştırır. Her seviye bonus kullanmadan da geçilebilir.
```

### Короткое описание (54/70)

```text
Otobüsleri çıkar, yolcuları renklerine göre yerleştir!
```

### Как играть (895/1000)

```text
"Otobüs Ateşi. Yolcuları Sırala" oyununda amaç, duraktaki tüm yolcuları doğru otobüslere bindirmektir.

1. Çıkış yolu açık olan bir otobüse dokunun. Önünde başka bir otobüs, garaj veya bariyer varsa hareket etmez.
2. Otobüs durağa gelir ve onun rengindeki yolcular boş koltuklara biner.
3. Dolan otobüs ayrılır ve park yerini boşaltır. Sıradaki yolcu farklı renkteyse otobüs yerinde bekler.
4. Tüm yerler dolduysa ve hiçbir otobüs çıkamıyorsa seviye biter. Yeniden başlatın, ekstra bir yer açın veya bir bonus kullanın.

Bonuslar:
• VIP — engellenmiş olsa bile herhangi bir otobüsü durağa gönderir.
• Sırala — koltuğu olan yolcuları sıranın önüne alır.
• Karıştır — park halindeki otobüslerin renklerini karıştırır.

Her seviyeden kazandığınız altınları bonuslara ve ekstra park yerlerine harcayabilirsiniz. Tüm seviyeler bonus olmadan da çözülebilir. Kontrol tek dokunuş veya fare tıklamasıdır.
```

### Описание для поисковиков (121/160)

```text
Otobüs park bulmacası: yolu açık otobüsleri gönder, yolcuları renklerine göre eşleştir ve seviyeleri tamamla. Hemen oyna!
```

### Ключевые слова (95/100)

```text
otobüs ateşi, otobüs bulmacası, otobüs oyunu, park bulmacası, renk eşleştirme, yolcuları sırala
```

---

## Чек-лист перед публикацией

- [ ] Название для каждого языка (`Busfieber. Sortiere die Fahrgäste`, `Bus Fever. Sort the Passengers`, `Fiebre del autobús. Ordena a los pasajeros`, `Автобусная лихорадка. Отсортируй пассажиров`, `Otobüs Ateşi. Yolcuları Sırala`) совпадает на обложке, иконке и скриншотах и не занято в каталоге.
- [ ] В «Описании» и «Как играть» название использовано полностью, в кавычках; в «Коротком описании» и SEO его нет.
- [ ] Иконка 512×512 PNG (`docs/store/icon_512.png`), обложка 800×470 PNG (`docs/store/cover_800x470.png`), минимум 2 скриншота для десктопа (16:9) и минимум 2 для мобильных (9:16 или 16:9).
- [ ] Горизонтальное видео геймплея (16:9, MP4, до 28 с) — обязательное поле.
- [ ] Языки карточки и игры: de, en, es, ru, tr.
- [ ] Скриншоты загружены: 5 универсальных из `docs/store/screenshots/universal/` или по 4 на каждый язык из `docs/store/screenshots/<lang>/`, в обоих размерах.
- [ ] Возрастной рейтинг 0+, категории «Головоломки» и «Казуальные».
