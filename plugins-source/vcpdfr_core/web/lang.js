"use strict";
// Every text of the page. One line: key | en | de | es | fr | ru | tr | uk | zh-CN. What comes from the game is already translated.
const LANGS = ["en", "de", "es", "fr", "ru", "tr", "uk", "zh-CN"];
const TEXT = Object.fromEntries(`
home|Overview|Übersicht|Resumen|Vue d'ensemble|Обзор|Genel bakış|Огляд|概览
calls|Calls|Einsätze|Avisos|Interventions|Вызовы|Çağrılar|Виклики|出警
lookup|Lookup|Abfrage|Consulta|Recherche|Поиск|Sorgu|Пошук|查询
alpr|Plate reader|Kennzeichenleser|Lector de matrículas|Lecteur de plaques|Чтение номеров|Plaka okuyucu|Зчитування номерів|车牌识别
cases|Case files|Fallakten|Expedientes|Dossiers|Дела|Dava dosyaları|Справи|案件档案
evidence|Evidence|Beweise|Pruebas|Preuves|Улики|Deliller|Докази|证据
reports|Reports|Berichte|Informes|Rapports|Рапорты|Raporlar|Рапорти|报告
radio|Radio|Funk|Radio|Radio|Рация|Telsiz|Рація|电台
notes|Notes|Notizen|Notas|Notes|Заметки|Notlar|Нотатки|笔记
stats|Statistics|Statistik|Estadísticas|Statistiques|Статистика|İstatistikler|Статистика|统计
codes|Radio codes|Funkcodes|Códigos|Codes radio|Коды|Telsiz kodları|Коди|无线电代码
settings|Settings|Einstellungen|Ajustes|Paramètres|Настройки|Ayarlar|Налаштування|设置
off|Off duty|Ausser Dienst|Fuera de servicio|Hors service|Не на службе|Görev dışı|Не на службі|下班
patrol|On patrol|Auf Streife|De patrulla|En patrouille|Патруль|Devriyede|Патруль|巡逻中
swat|SWAT duty|SWAT-Dienst|Servicio SWAT|Service SWAT|Служба SWAT|SWAT görevi|Служба SWAT|特警执勤
military|Military|Militär|Militar|Militaire|Военная служба|Askeri|Військова служба|军事
offer|Call waiting|Einsatz wartet|Aviso en espera|Appel en attente|Ожидает вызов|Çağrı bekliyor|Очікує виклик|待接警情
responding|On the way|Auf Anfahrt|En camino|En route|В пути|Yolda|У дорозі|赶往现场
stop|Stop|Kontrolle|Control|Contrôle|Проверка|Kontrol|Перевірка|检查
pursuit|Pursuit|Verfolgung|Persecución|Poursuite|Погоня|Takip|Погоня|追捕
shootout|Shots fired|Schusswechsel|Tiroteo|Coups de feu|Стрельба|Silahlı çatışma|Стрілянина|枪战
callout|On a call|Im Einsatz|En un aviso|En intervention|На вызове|Görevde|На виклику|处理中
scene|On scene|Am Einsatzort|En el lugar|Sur place|На месте|Olay yerinde|На місці|现场
waiting_game|Waiting for the game. Go on duty or keep playing.|Warte auf das Spiel. Geh in den Dienst oder spiel weiter.|Esperando al juego. Entra de servicio o sigue jugando.|En attente du jeu. Prenez votre service ou continuez à jouer.|Ожидание игры. Заступите на службу или играйте дальше.|Oyun bekleniyor. Göreve başlayın veya oynamaya devam edin.|Очікування гри. Заступіть на службу або грайте далі.|等待游戏。请上班或继续游戏。
lost|No connection to the game. The files come back when it runs again.|Keine Verbindung zum Spiel. Die Akten sind wieder da, sobald es läuft.|Sin conexión con el juego. Los expedientes vuelven cuando esté en marcha.|Pas de connexion au jeu. Les dossiers reviennent dès qu'il tourne.|Нет связи с игрой. Дела появятся, когда она запустится.|Oyunla bağlantı yok. Oyun çalışınca dosyalar geri gelir.|Немає зв'язку з грою. Справи з'являться, коли вона запуститься.|未连接到游戏。游戏运行后档案会恢复。
rank|Rank|Rang|Rango|Grade|Звание|Rütbe|Звання|警衔
money|Money|Geld|Dinero|Argent|Деньги|Para|Гроші|金钱
reputation|Reputation|Ansehen|Reputación|Réputation|Репутация|İtibar|Репутація|声誉
prisoners|Prisoners|Gefangene|Detenidos|Détenus|Задержанные|Tutuklular|Затримані|在押人员
area|Area|Gebiet|Zona|Secteur|Район|Bölge|Район|区域
accept|Accept|Annehmen|Aceptar|Accepter|Принять|Kabul et|Прийняти|接受
decline|Decline|Ablehnen|Rechazar|Refuser|Отказаться|Reddet|Відхилити|拒绝
end_call|End call|Einsatz beenden|Terminar aviso|Terminer l'intervention|Завершить вызов|Çağrıyı bitir|Завершити виклик|结束任务
current_call|Current call|Aktueller Einsatz|Aviso actual|Intervention en cours|Текущий вызов|Geçerli çağrı|Поточний виклик|当前任务
no_call|No call right now.|Gerade kein Einsatz.|Ningún aviso ahora.|Aucune intervention en cours.|Сейчас вызовов нет.|Şu anda çağrı yok.|Зараз викликів немає.|当前没有任务。
evidence_due|Evidence still has to be handed in at the station. Only then is the call over.|Es sind noch Beweise auf dem Revier abzugeben. Erst dann ist der Einsatz zu Ende.|Faltan pruebas por entregar en la comisaría. Solo entonces termina el aviso.|Des preuves restent à déposer au commissariat. L'intervention ne se termine qu'ensuite.|Нужно сдать улики в участок. Только тогда вызов завершён.|Karakola teslim edilecek deliller var. Görev ancak o zaman biter.|Потрібно здати докази у відділок. Лише тоді виклик завершено.|仍需到警察局上交证据，之后任务才结束。
person_here|Person at the stop|Person in der Kontrolle|Persona en el control|Personne contrôlée|Проверяемый|Kontrol edilen kişi|Особа на перевірці|受检人员
ask_id|Ask for the papers in the game, then they are shown here.|Frag im Spiel nach den Papieren, dann stehen sie hier.|Pide la documentación en el juego y aparecerá aquí.|Demandez les papiers dans le jeu, ils s'afficheront ici.|Попросите документы в игре, и они появятся здесь.|Oyunda belgeleri isteyin, burada görünür.|Попросіть документи в грі, і вони з'являться тут.|在游戏中要求出示证件，随后显示在此。
quick|Quick actions|Schnellzugriff|Acciones rápidas|Actions rapides|Быстрые действия|Hızlı işlemler|Швидкі дії|快捷操作
backup|Backup|Verstärkung|Refuerzos|Renfort|Подкрепление|Destek|Підкріплення|增援
ambulance|Ambulance|Krankenwagen|Ambulancia|Ambulance|Скорая|Ambulans|Швидка|救护车
tow|Tow truck|Abschleppwagen|Grúa|Dépanneuse|Эвакуатор|Çekici|Евакуатор|拖车
transport|Prisoner transport|Gefangenentransport|Traslado de detenidos|Transport de détenus|Перевозка задержанных|Tutuklu nakli|Перевезення затриманих|押送
check_plate|Check car ahead|Auto vor mir prüfen|Comprobar coche delante|Vérifier la voiture devant|Проверить авто впереди|Öndeki aracı sorgula|Перевірити авто попереду|检查前方车辆
photo|Take photo|Foto machen|Hacer foto|Prendre une photo|Сделать фото|Fotoğraf çek|Зробити фото|拍照
journal|Journal|Verlauf|Registro|Journal|Журнал|Günlük|Журнал|日志
nothing|Nothing here yet.|Noch nichts da.|Aún no hay nada.|Rien pour l'instant.|Пока пусто.|Henüz bir şey yok.|Поки порожньо.|暂无内容。
search_hint|Name or plate|Name oder Kennzeichen|Nombre o matrícula|Nom ou plaque|Имя или номер|İsim veya plaka|Ім'я або номер|姓名或车牌
ask_dispatch|Ask dispatch for this plate|Dieses Kennzeichen bei der Zentrale abfragen|Consultar esta matrícula en la central|Demander cette plaque au central|Запросить номер у диспетчера|Bu plakayı merkeze sor|Запитати номер у диспетчера|向调度中心查询此车牌
lookup_info|Shows everybody you checked and every car whose plate was run.|Zeigt alle, die du kontrolliert hast, und jedes abgefragte Auto.|Muestra a todos los que has comprobado y cada coche consultado.|Affiche toutes les personnes contrôlées et chaque voiture vérifiée.|Показывает всех проверенных людей и автомобили.|Kontrol ettiğiniz herkesi ve sorgulanan her aracı gösterir.|Показує всіх перевірених людей і автомобілі.|显示所有已检查的人员和已查询的车辆。
people|People|Personen|Personas|Personnes|Люди|Kişiler|Люди|人员
cars|Cars|Fahrzeuge|Vehículos|Véhicules|Автомобили|Araçlar|Автомобілі|车辆
license|Driver license|Führerschein|Permiso de conducir|Permis de conduire|Водительские права|Ehliyet|Посвідчення водія|驾驶证
born|Born|Geboren|Nacimiento|Né le|Дата рождения|Doğum|Народження|出生
address|Address|Adresse|Dirección|Adresse|Адрес|Adres|Адреса|地址
number|Number|Nummer|Número|Numéro|Номер|Numara|Номер|号码
expires|Expires|Gültig bis|Caduca|Expire le|Действует до|Geçerlilik|Дійсне до|有效期至
priors|Earlier record|Vorgeschichte|Antecedentes|Antécédents|Прежние записи|Sabıka kaydı|Попередні записи|以往记录
history|What happened with you|Mit dir erlebt|Historial contigo|Historique avec vous|История с вами|Sizinle geçmişi|Історія з вами|与你的记录
warrant|Wanted|Haftbefehl|Orden de arresto|Mandat d'arrêt|В розыске|Aranıyor|У розшуку|通缉
owner|Owner|Halter|Titular|Titulaire|Владелец|Sahibi|Власник|车主
registration|Registration|Zulassung|Matriculación|Immatriculation|Регистрация|Ruhsat|Реєстрація|登记
insurance|Insurance|Versicherung|Seguro|Assurance|Страховка|Sigorta|Страхування|保险
model|Model|Modell|Modelo|Modèle|Модель|Model|Модель|型号
Valid|Valid|Gültig|Válido|Valide|Действует|Geçerli|Дійсне|有效
Expired|Expired|Abgelaufen|Caducado|Expiré|Просрочено|Süresi dolmuş|Прострочено|过期
Suspended|Suspended|Entzogen|Suspendido|Suspendu|Приостановлено|Askıya alınmış|Призупинено|暂停
None|None|Keine|Ninguno|Aucun|Нет|Yok|Немає|无
v_stolen|Stolen|Gestohlen|Robado|Volé|Угнан|Çalıntı|Викрадено|被盗
v_warrant|Owner wanted|Halter gesucht|Titular buscado|Titulaire recherché|Владелец в розыске|Sahibi aranıyor|Власник у розшуку|车主被通缉
v_papers|Papers|Papiere|Papeles|Papiers|Документы|Belgeler|Документи|证件问题
v_ok|Clear|In Ordnung|En regla|En règle|Чисто|Temiz|Чисто|正常
alpr_info|Reads the cars around you while you drive and this page is open.|Liest die Autos um dich herum, solange du fährst und diese Seite offen ist.|Lee los coches a tu alrededor mientras conduces y esta página está abierta.|Lit les voitures autour de vous pendant que vous roulez et que cette page est ouverte.|Считывает машины вокруг, пока вы едете и страница открыта.|Siz sürerken ve bu sayfa açıkken çevredeki araçları okur.|Зчитує авто навколо, поки ви їдете і сторінка відкрита.|驾驶时且本页打开时读取周围车辆。
switched_on|On|An|Activado|Activé|Вкл.|Açık|Увімк.|开
switched_off|Off|Aus|Desactivado|Désactivé|Выкл.|Kapalı|Вимк.|关
charges|Charges|Tatvorwürfe|Cargos|Chefs d'accusation|Обвинения|Suçlamalar|Обвинувачення|指控
proven|Proven|Bewiesen|Probado|Prouvé|Доказано|Kanıtlandı|Доведено|已证实
not_proven|Not proven|Nicht bewiesen|No probado|Non prouvé|Не доказано|Kanıtlanmadı|Не доведено|未证实
pictures|Evidence and pictures|Beweise und Bilder|Pruebas y fotos|Preuves et photos|Улики и фото|Deliller ve fotoğraflar|Докази та фото|证据与照片
verdict|Verdict|Urteil|Sentencia|Jugement|Приговор|Karar|Вирок|判决
s_custody|In custody|In Gewahrsam|Detenido|En garde à vue|Под стражей|Gözaltında|Під вартою|拘留中
s_waiting|Waiting for the evidence|Wartet auf Beweise|Esperando pruebas|En attente des preuves|Ожидает улик|Delil bekleniyor|Очікує на докази|等待证据
s_charged|Convicted|Verurteilt|Condenado|Condamné|Осуждён|Mahkum edildi|Засуджено|已定罪
s_part|Convicted in part|Teilweise verurteilt|Condenado en parte|Condamné en partie|Осуждён частично|Kısmen mahkum|Засуджено частково|部分定罪
s_dismissed|No charges, too little evidence|Keine Anklage, zu wenig Beweise|Sin cargos, pocas pruebas|Pas de poursuites, trop peu de preuves|Без обвинения, мало улик|Dava yok, delil yetersiz|Без обвинувачення, мало доказів|未起诉，证据不足
unknown_person|Unknown person|Unbekannt|Persona desconocida|Inconnu|Неизвестный|Bilinmeyen kişi|Невідома особа|未知人员
fine|Fine|Geldstrafe|Multa|Amende|Штраф|Para cezası|Штраф|罚款
prison|{1} months in prison|{1} Monate Haft|{1} meses de prisión|{1} mois de prison|{1} мес. тюрьмы|{1} ay hapis|{1} міс. ув'язнення|监禁 {1} 个月
prison_years|{1} years in prison|{1} Jahre Haft|{1} años de prisión|{1} ans de prison|{1} лет тюрьмы|{1} yıl hapis|{1} років ув'язнення|监禁 {1} 年
write_arrest|Write the arrest report|Festnahmebericht schreiben|Redactar informe de arresto|Rédiger le rapport d'arrestation|Написать рапорт об аресте|Tutuklama raporu yaz|Написати рапорт про арешт|撰写逮捕报告
where_hand|In your backpack|In deinem Rucksack|En tu mochila|Dans votre sac à dos|В вашем рюкзаке|Sırt çantanızda|У вашому рюкзаку|在背包中
where_trunk|In the trunk|Im Kofferraum|En el maletero|Dans le coffre|В багажнике|Bagajda|У багажнику|在后备箱
where_station|At the station|Auf dem Revier|En la comisaría|Au commissariat|В участке|Karakolda|У відділку|在警察局
where_lost|Lost|Verloren|Perdido|Perdu|Утеряно|Kayıp|Втрачено|已丢失
found_on|Found on|Gefunden bei|Encontrado en|Trouvé sur|Найдено у|Bulunduğu kişi|Знайдено в|发现于
crime_scene|Crime scene|Tatort|Escena del crimen|Scène de crime|Место преступления|Olay yeri|Місце злочину|犯罪现场
new_report|New report|Neuer Bericht|Nuevo informe|Nouveau rapport|Новый рапорт|Yeni rapor|Новий рапорт|新建报告
file_report|File report|Bericht abgeben|Presentar informe|Déposer le rapport|Сдать рапорт|Raporu teslim et|Здати рапорт|提交报告
save_draft|Save draft|Entwurf speichern|Guardar borrador|Enregistrer le brouillon|Сохранить черновик|Taslağı kaydet|Зберегти чернетку|保存草稿
draft|Draft|Entwurf|Borrador|Brouillon|Черновик|Taslak|Чернетка|草稿
filed|Filed|Abgegeben|Presentado|Déposé|Сдан|Teslim edildi|Здано|已提交
delete|Delete|Löschen|Eliminar|Supprimer|Удалить|Sil|Видалити|删除
sure|Delete this for good?|Endgültig löschen?|¿Eliminar definitivamente?|Supprimer définitivement ?|Удалить навсегда?|Kalıcı olarak silinsin mi?|Видалити назавжди?|确定永久删除？
print|Print|Drucken|Imprimir|Imprimer|Печать|Yazdır|Друк|打印
save|Save|Speichern|Guardar|Enregistrer|Сохранить|Kaydet|Зберегти|保存
saved|Saved.|Gespeichert.|Guardado.|Enregistré.|Сохранено.|Kaydedildi.|Збережено.|已保存。
back|Back|Zurück|Volver|Retour|Назад|Geri|Назад|返回
new_note|New note|Neue Notiz|Nueva nota|Nouvelle note|Новая заметка|Yeni not|Нова нотатка|新建笔记
own_layouts|Your own report types|Eigene Berichtsarten|Tus tipos de informe|Vos propres types de rapport|Свои виды рапортов|Kendi rapor türleriniz|Власні види рапортів|自定义报告类型
new_layout|New report type|Neue Berichtsart|Nuevo tipo de informe|Nouveau type de rapport|Новый вид рапорта|Yeni rapor türü|Новий вид рапорту|新建报告类型
layout_name|Name of the report|Name des Berichts|Nombre del informe|Nom du rapport|Название рапорта|Rapor adı|Назва рапорту|报告名称
add_field|Add field|Feld hinzufügen|Añadir campo|Ajouter un champ|Добавить поле|Alan ekle|Додати поле|添加字段
field_name|Label|Beschriftung|Etiqueta|Libellé|Подпись|Etiket|Підпис|标签
field_type|Type|Art|Tipo|Type|Тип|Tür|Тип|类型
field_options|Choices, separated by commas|Auswahl, mit Komma getrennt|Opciones, separadas por comas|Choix, séparés par des virgules|Варианты через запятую|Seçenekler, virgülle ayrılmış|Варіанти через кому|选项，用逗号分隔
t_text|Short text|Kurzer Text|Texto corto|Texte court|Короткий текст|Kısa metin|Короткий текст|短文本
t_long|Long text|Langer Text|Texto largo|Texte long|Длинный текст|Uzun metin|Довгий текст|长文本
t_number|Number|Zahl|Número|Nombre|Число|Sayı|Число|数字
t_date|Date|Datum|Fecha|Date|Дата|Tarih|Дата|日期
t_choice|Choice|Auswahl|Selección|Choix|Выбор|Seçim|Вибір|选择
t_check|Yes or no|Ja oder nein|Sí o no|Oui ou non|Да или нет|Evet veya hayır|Так або ні|是或否
t_person|Person|Person|Persona|Personne|Человек|Kişi|Особа|人员
t_car|Plate|Kennzeichen|Matrícula|Plaque|Номер машины|Plaka|Номер авто|车牌
t_case|Case|Fall|Caso|Affaire|Дело|Dava|Справа|案件
r_incident|Incident report|Einsatzbericht|Informe de incidente|Rapport d'intervention|Рапорт о происшествии|Olay raporu|Рапорт про подію|事件报告
r_arrest|Arrest report|Festnahmebericht|Informe de arresto|Rapport d'arrestation|Рапорт об аресте|Tutuklama raporu|Рапорт про арешт|逮捕报告
r_ticket|Citation|Bussgeldbescheid|Multa|Contravention|Протокол о штрафе|Trafik cezası|Протокол про штраф|罚单
r_stop|Traffic stop report|Kontrollbericht|Informe de control|Rapport de contrôle|Рапорт о проверке|Trafik kontrol raporu|Рапорт про перевірку|交通检查报告
r_search|Search report|Durchsuchungsbericht|Informe de registro|Rapport de fouille|Рапорт об обыске|Arama raporu|Рапорт про обшук|搜查报告
r_impound|Impound report|Abschleppbericht|Informe de depósito|Rapport de fourrière|Рапорт об эвакуации|Araç çekme raporu|Рапорт про евакуацію|扣车报告
r_accident|Accident report|Unfallbericht|Informe de accidente|Rapport d'accident|Рапорт о ДТП|Kaza raporu|Рапорт про ДТП|事故报告
r_death|Death report|Todesfallbericht|Informe de fallecimiento|Rapport de décès|Рапорт о смерти|Ölüm raporu|Рапорт про смерть|死亡报告
r_patrol|Patrol report|Streifenbericht|Informe de patrulla|Rapport de patrouille|Рапорт о патруле|Devriye raporu|Рапорт про патруль|巡逻报告
f_officer|Officer|Beamter|Agente|Agent|Сотрудник|Memur|Співробітник|警官
f_date|Date|Datum|Fecha|Date|Дата|Tarih|Дата|日期
f_time|Time|Uhrzeit|Hora|Heure|Время|Saat|Час|时间
f_place|Place|Ort|Lugar|Lieu|Место|Yer|Місце|地点
f_person|Person|Person|Persona|Personne|Человек|Kişi|Особа|人员
f_car|Plate|Kennzeichen|Matrícula|Plaque|Номер машины|Plaka|Номер авто|车牌
f_case|Case|Fall|Caso|Affaire|Дело|Dava|Справа|案件
f_charges|Charges|Tatvorwürfe|Cargos|Chefs d'accusation|Обвинения|Suçlamalar|Обвинувачення|指控
f_offence|Offence|Verstoss|Infracción|Infraction|Нарушение|İhlal|Порушення|违规
f_fine|Fine in $|Busse in $|Multa en $|Amende en $|Штраф в $|Ceza ($)|Штраф у $|罚款（$）
f_found|What was found|Was gefunden wurde|Qué se encontró|Ce qui a été trouvé|Что найдено|Bulunanlar|Що знайдено|发现物品
f_reason|Reason|Grund|Motivo|Motif|Причина|Sebep|Причина|原因
f_force|Force was used|Gewalt angewendet|Se usó la fuerza|Usage de la force|Применена сила|Güç kullanıldı|Застосовано силу|使用了武力
f_injured|Injured|Verletzte|Heridos|Blessés|Пострадавшие|Yaralılar|Постраждалі|受伤人数
f_other|Others involved|Weitere Beteiligte|Otros implicados|Autres personnes impliquées|Другие участники|Diğer ilgililer|Інші учасники|其他相关人员
f_result|Result|Ergebnis|Resultado|Résultat|Результат|Sonuç|Результат|结果
f_text|What happened|Was passiert ist|Qué ocurrió|Ce qui s'est passé|Что произошло|Ne oldu|Що сталося|经过
o_warned|Warned|Verwarnt|Advertido|Averti|Предупреждён|Uyarıldı|Попереджено|警告
o_ticket|Fined|Gebüsst|Multado|Verbalisé|Оштрафован|Ceza yazıldı|Оштрафовано|已罚款
o_arrest|Arrested|Festgenommen|Arrestado|Arrêté|Арестован|Tutuklandı|Заарештовано|已逮捕
o_release|Released|Entlassen|Liberado|Relâché|Отпущен|Serbest bırakıldı|Відпущено|已释放
totals|All shifts|Alle Schichten|Todos los turnos|Tous les services|Все смены|Tüm vardiyalar|Усі зміни|所有班次
this_shift|This shift|Diese Schicht|Este turno|Ce service|Эта смена|Bu vardiya|Ця зміна|本班次
arrests|Arrests|Festnahmen|Arrestos|Arrestations|Аресты|Tutuklamalar|Арешти|逮捕
citations|Citations|Bussen|Multas|Contraventions|Штрафы|Cezalar|Штрафи|罚单数
warnings|Warnings|Verwarnungen|Advertencias|Avertissements|Предупреждения|Uyarılar|Попередження|警告数
pursuits|Pursuits|Verfolgungen|Persecuciones|Poursuites|Погони|Takipler|Погоні|追捕数
won|Cases won|Fälle gewonnen|Casos ganados|Affaires gagnées|Дел выиграно|Kazanılan davalar|Виграно справ|胜诉
lost_cases|Cases lost|Fälle verloren|Casos perdidos|Affaires perdues|Дел проиграно|Kaybedilen davalar|Програно справ|败诉
mistakes|Mistakes|Fehler|Errores|Erreurs|Ошибки|Hatalar|Помилки|失误
time|Time|Zeit|Tiempo|Durée|Время|Süre|Час|时长
pay|Pay|Lohn|Sueldo|Salaire|Зарплата|Maaş|Платня|工资
minutes|{1} min|{1} Min.|{1} min|{1} min|{1} мин|{1} dk|{1} хв|{1} 分钟
career|Career|Laufbahn|Carrera|Carrière|Карьера|Kariyer|Кар'єра|生涯
career_info|Each department has a progress of its own: rank, experience, money, reputation, weapons and uniform. You change off duty, here or at the station.|Jede Dienststelle hat ihren eigenen Fortschritt: Rang, XP, Geld, Ansehen, Waffen und Uniform. Wechseln geht ausser Dienst, hier oder am Revier.|Cada departamento tiene su propio progreso: rango, experiencia, dinero, reputación, armas y uniforme. Se cambia fuera de servicio, aquí o en la comisaría.|Chaque service a sa propre progression : grade, expérience, argent, réputation, armes et uniforme. On change hors service, ici ou au commissariat.|У каждого управления свой прогресс: звание, опыт, деньги, репутация, оружие и форма. Смена вне службы, здесь или в участке.|Her birimin kendi ilerlemesi vardır: rütbe, deneyim, para, itibar, silah ve üniforma. Görev dışında burada veya karakolda değiştirilir.|Кожне управління має власний прогрес: звання, досвід, гроші, репутацію, зброю та форму. Зміна поза службою, тут або у відділку.|每个部门都有自己的进度：警衔、经验、金钱、声誉、武器和制服。下班后可在此处或警察局更换。
zones|Patrol zones|Patrouillenzonen|Zonas de patrulla|Zones de patrouille|Зоны патруля|Devriye bölgeleri|Зони патрулювання|巡逻区
zones_info|Bright: your zone. Dispatch calls you only there. Click a station to see its career.|Hell: deine Zone. Nur dort bekommst du Einsätze. Klick auf ein Revier, um die Laufbahn dort zu sehen.|En claro: tu zona. Solo allí recibes avisos. Haz clic en una comisaría para ver su carrera.|En clair : votre zone. Le central ne vous appelle que là. Cliquez sur un poste pour voir sa carrière.|Яркое: ваша зона. Вызовы приходят только там. Нажмите на участок, чтобы увидеть карьеру.|Parlak: bölgeniz. Çağrılar yalnızca orada gelir. Kariyeri görmek için bir karakola tıklayın.|Яскраве: ваша зона. Виклики надходять лише там. Натисніть на відділок, щоб побачити кар'єру.|明亮处：你的辖区。只有在那里才会收到警情。点击警察局查看其生涯。
swat_duty|SWAT duty|SWAT-Dienst|Servicio SWAT|Service SWAT|Служба SWAT|SWAT görevi|Служба SWAT|SWAT 任务
swat_open|open to you|freigeschaltet|disponible|ouvert|доступна|açık|доступна|已开放
swat_from|from the rank of {1}|ab Rang {1}|desde el rango {1}|à partir du grade {1}|со звания {1}|{1} rütbesinden itibaren|зі звання {1}|需达到 {1}
uniforms|Uniforms|Uniformen|Uniformes|Tenues|Форма|Üniformalar|Форма|制服
out_of_zone|Outside your zone|Ausserhalb deiner Zone|Fuera de tu zona|Hors de votre zone|Вне вашей зоны|Bölgenizin dışında|Поза вашою зоною|辖区之外
change_here|Change to this department|Zu dieser Dienststelle wechseln|Cambiar a este departamento|Passer dans ce service|Перейти в это управление|Bu birime geç|Перейти до цього управління|调到此部门
playing|Active|Aktiv|Activo|Actif|Активно|Etkin|Активне|当前
not_started|Not started yet|Noch nicht begonnen|Sin empezar|Pas encore commencé|Ещё не начато|Henüz başlanmadı|Ще не розпочато|尚未开始
reset|Reset progress|Fortschritt zurücksetzen|Restablecer progreso|Effacer la progression|Сбросить прогресс|İlerlemeyi sıfırla|Скинути прогрес|重置进度
reset_all|Reset all departments|Alle Dienststellen zurücksetzen|Restablecer todos los departamentos|Effacer tous les services|Сбросить все управления|Tüm birimleri sıfırla|Скинути всі управління|重置所有部门
undo_reset|Take back the reset|Zurücksetzen rückgängig machen|Deshacer el restablecimiento|Annuler l'effacement|Отменить сброс|Sıfırlamayı geri al|Скасувати скидання|撤销重置
sure_reset|Start again as a Cadet at {1}? Rank, money, weapons and figures of this department are deleted. You can take back the last reset.|Bei {1} wieder als Cadet anfangen? Rang, Geld, Waffen und Statistik dieser Dienststelle werden gelöscht. Den letzten Reset kannst du rückgängig machen.|¿Empezar de nuevo como Cadet en {1}? Se borran rango, dinero, armas y estadísticas de este departamento. El último restablecimiento se puede deshacer.|Recommencer comme Cadet : {1} ? Grade, argent, armes et chiffres de ce service sont effacés. Le dernier effacement peut être annulé.|Начать заново с Cadet в {1}? Звание, деньги, оружие и статистика этого управления удалятся. Последний сброс можно отменить.|{1} biriminde yeniden Cadet olarak başlansın mı? Bu birimin rütbe, para, silah ve istatistikleri silinir. Son sıfırlama geri alınabilir.|Почати знову з Cadet у {1}? Звання, гроші, зброя та статистика цього управління видаляться. Останнє скидання можна скасувати.|在 {1} 重新从 Cadet 开始？该部门的警衔、金钱、武器和统计将被删除。可以撤销最近一次重置。
sure_all|Delete the progress in ALL departments? This cannot be taken back.|Den Fortschritt in ALLEN Dienststellen löschen? Das lässt sich nicht rückgängig machen.|¿Borrar el progreso de TODOS los departamentos? No se puede deshacer.|Effacer la progression dans TOUS les services ? C'est définitif.|Удалить прогресс во ВСЕХ управлениях? Это нельзя отменить.|TÜM birimlerdeki ilerleme silinsin mi? Bu geri alınamaz.|Видалити прогрес у ВСІХ управліннях? Це не можна скасувати.|删除所有部门的进度？此操作无法撤销。
off_duty_only|Go off duty first, then you can change this.|Beende zuerst den Dienst, dann kannst du das ändern.|Termina antes el servicio para cambiarlo.|Quittez d'abord le service pour changer cela.|Сначала закончите службу.|Bunu değiştirmek için önce görevi bitirin.|Спершу завершіть службу.|请先下班再更改。
shifts|Shifts|Schichten|Turnos|Services|Смены|Vardiyalar|Зміни|班次
everybody|All departments|Alle Dienststellen|Todos los departamentos|Tous les services|Все управления|Tüm birimler|Усі управління|所有部门
hours|{1} h {2} min|{1} Std. {2} Min.|{1} h {2} min|{1} h {2} min|{1} ч {2} мин|{1} sa {2} dk|{1} год {2} хв|{1} 小时 {2} 分
l_shifts|Shifts|Schichten|Turnos|Services|Смены|Vardiyalar|Зміни|班次
l_secs|Time on duty|Dienstzeit|Tiempo de servicio|Temps de service|Время службы|Görev süresi|Час служби|执勤时间
l_calls|Calls|Einsätze|Avisos|Interventions|Вызовы|Çağrılar|Виклики|出警
l_arrests|Arrests|Festnahmen|Arrestos|Arrestations|Аресты|Tutuklamalar|Арешти|逮捕
l_citations|Citations|Bussen|Multas|Contraventions|Штрафы|Cezalar|Штрафи|罚单
l_warnings|Warnings|Verwarnungen|Advertencias|Avertissements|Предупреждения|Uyarılar|Попередження|警告
l_pursuits|Pursuits|Verfolgungen|Persecuciones|Poursuites|Погони|Takipler|Погоні|追捕
l_shootouts|Shootouts secured|Schiessereien gesichert|Tiroteos controlados|Fusillades sécurisées|Перестрелки|Güvenceye alınan çatışmalar|Перестрілки|已控制枪战
l_evidence|Evidence handed in|Beweise abgegeben|Pruebas entregadas|Preuves déposées|Сдано улик|Teslim edilen deliller|Здано доказів|已上交证据
l_won|Cases won|Fälle gewonnen|Casos ganados|Affaires gagnées|Дел выиграно|Kazanılan davalar|Виграно справ|胜诉
l_lost|Cases lost|Fälle verloren|Casos perdidos|Affaires perdues|Дел проиграно|Kaybedilen davalar|Програно справ|败诉
l_force|Serious misconduct|Schwere Verfehlungen|Faltas graves|Fautes graves|Грубые нарушения|Ağır ihlaller|Грубі порушення|严重违规
l_earned|Money earned|Verdientes Geld|Dinero ganado|Argent gagné|Заработано|Kazanılan para|Зароблено|已赚金钱
l_best_shift|Best shift|Beste Schicht|Mejor turno|Meilleur service|Лучшая смена|En iyi vardiya|Найкраща зміна|最佳班次
phone|Phone or tablet|Handy oder Tablet|Móvil o tableta|Téléphone ou tablette|Телефон или планшет|Telefon veya tablet|Телефон або планшет|手机或平板
phone_info|Opens this page to your home network. Other devices need the PIN. Windows may ask once whether the game may use the network.|Öffnet diese Seite für dein Heimnetz. Andere Geräte brauchen die PIN. Windows fragt vielleicht einmal, ob das Spiel ins Netz darf.|Abre esta página a tu red doméstica. Otros dispositivos necesitan el PIN. Windows puede preguntar una vez si el juego puede usar la red.|Ouvre cette page à votre réseau domestique. Les autres appareils ont besoin du code PIN. Windows peut demander une fois si le jeu peut utiliser le réseau.|Открывает страницу для домашней сети. Другим устройствам нужен PIN. Windows может один раз спросить разрешение для игры.|Bu sayfayı ev ağınıza açar. Diğer cihazlar PIN ister. Windows bir kez oyunun ağı kullanmasına izin verilsin mi diye sorabilir.|Відкриває сторінку для домашньої мережі. Іншим пристроям потрібен PIN. Windows може один раз запитати дозвіл для гри.|向家庭网络开放此页面。其他设备需要 PIN。Windows 可能会询问一次是否允许游戏使用网络。
health|Mod and interfaces|Mod und Schnittstellen|Mod e interfaces|Mod et interfaces|Мод и интерфейсы|Mod ve arayüzler|Мод та інтерфейси|模组与接口
pin_title|Enter the PIN from the PC|PIN vom PC eingeben|Introduce el PIN del PC|Entrez le code PIN du PC|Введите PIN с компьютера|Bilgisayardaki PIN'i girin|Введіть PIN з комп'ютера|输入电脑上的 PIN
pin_where|It stands in the radio under "Dispatch and missions" and on the PC under Settings.|Sie steht im Funkgerät unter „Zentrale“ und am PC unter Einstellungen.|Está en la radio, en la página de la central, y en el PC en Ajustes.|Il est dans la radio, page du central, et sur le PC dans Paramètres.|Он в рации на странице диспетчера и на ПК в настройках.|Telsizde merkez sayfasında ve bilgisayarda Ayarlar'da yazar.|Він у рації на сторінці диспетчера та на ПК в налаштуваннях.|在电台的调度页面和电脑的设置中可见。
wrong_pin|That PIN is wrong.|Diese PIN ist falsch.|Ese PIN no es correcto.|Ce code PIN est faux.|Неверный PIN.|PIN yanlış.|Неправильний PIN.|PIN 错误。
locked|Too many tries. Wait a minute.|Zu viele Versuche. Warte eine Minute.|Demasiados intentos. Espera un minuto.|Trop d'essais. Attendez une minute.|Слишком много попыток. Подождите минуту.|Çok fazla deneme. Bir dakika bekleyin.|Забагато спроб. Зачекайте хвилину.|尝试次数过多，请等一分钟。
too_long|That is too long to save.|Das ist zu lang zum Speichern.|Es demasiado largo para guardar.|C'est trop long pour être enregistré.|Слишком длинный текст.|Kaydetmek için çok uzun.|Занадто довгий текст.|内容过长，无法保存。
full|No more room. Delete something old first.|Kein Platz mehr. Lösch zuerst etwas Altes.|No queda espacio. Elimina algo antiguo.|Plus de place. Supprimez d'abord un ancien élément.|Нет места. Удалите что-нибудь старое.|Yer kalmadı. Önce eski bir şeyi silin.|Немає місця. Видаліть щось старе.|空间已满，请先删除旧内容。
failed|That did not work. Is the game running?|Das hat nicht geklappt. Läuft das Spiel?|No ha funcionado. ¿Está el juego en marcha?|Cela n'a pas marché. Le jeu tourne-t-il ?|Не получилось. Игра запущена?|Olmadı. Oyun çalışıyor mu?|Не вдалося. Гра запущена?|操作失败。游戏在运行吗？
c_offered|Offered|Angeboten|Ofrecido|Proposé|Предложен|Teklif edildi|Запропоновано|待接
c_active|Active|Läuft|En curso|En cours|Активен|Devam ediyor|Триває|进行中
c_done|Done|Erledigt|Terminado|Terminé|Завершён|Tamamlandı|Завершено|已完成
c_missed|Given to another unit|An andere Einheit|Pasado a otra unidad|Confié à une autre unité|Передан другой группе|Başka birime verildi|Передано іншій групі|已转交其他单位
j_call|New call|Neuer Einsatz|Nuevo aviso|Nouvel appel|Новый вызов|Yeni çağrı|Новий виклик|新警情
j_id|ID checked|Ausweis geprüft|Identidad comprobada|Identité vérifiée|Документы проверены|Kimlik kontrol edildi|Документи перевірено|已核查证件
j_plate|Plate|Kennzeichen|Matrícula|Plaque|Номер|Plaka|Номер|车牌
j_ticket|Citation|Busse|Multa|Contravention|Штраф|Ceza|Штраф|罚单
j_arrest|Arrest|Festnahme|Arresto|Arrestation|Арест|Tutuklama|Арешт|逮捕
j_release|Let go|Laufen gelassen|Liberado|Relâché|Отпущен|Serbest bırakıldı|Відпущено|放行
j_search|Search|Durchsuchung|Registro|Fouille|Обыск|Arama|Обшук|搜查
j_evidence|Evidence|Beweise|Pruebas|Preuves|Улики|Deliller|Докази|证据
j_photo|Photo|Foto|Foto|Photo|Фото|Fotoğraf|Фото|照片
j_verdict|Verdict|Urteil|Sentencia|Jugement|Приговор|Karar|Вирок|判决
j_xp|Experience|Erfahrung|Experiencia|Expérience|Опыт|Deneyim|Досвід|经验
j_duty|Duty|Dienst|Servicio|Service|Служба|Görev|Служба|执勤
j_report|Report|Bericht|Informe|Rapport|Рапорт|Rapor|Рапорт|报告
j_note|Message|Nachricht|Mensaje|Message|Сообщение|Mesaj|Повідомлення|消息
j_breath_test|Breath test|Alkoholtest|Alcoholemia|Alcootest|Алкотест|Alkol testi|Алкотест|酒精测试
j_drug_test|Drug test|Drogentest|Test de drogas|Test de drogues|Тест на наркотики|Uyuşturucu testi|Тест на наркотики|毒品测试
positive|Positive|Positiv|Positivo|Positif|Положительный|Pozitif|Позитивний|阳性
negative|Negative|Negativ|Negativo|Négatif|Отрицательный|Negatif|Негативний|阴性
nothing_found|Nothing found|Nichts gefunden|Nada encontrado|Rien trouvé|Ничего не найдено|Bir şey bulunamadı|Нічого не знайдено|未发现
refresh|Refresh|Aktualisieren|Actualizar|Actualiser|Обновить|Yenile|Оновити|刷新
`.trim().split("\n").map((line) => { const [key, ...t] = line.split("|"); return [key, t]; }));

let lang = "en";
function setLanguage(id) {
  if (LANGS.includes(id)) lang = id;
  document.documentElement.lang = lang;
}
function T(key, ...values) {
  const t = TEXT[key];
  const text = t ? t[LANGS.indexOf(lang)] || t[0] : String(key);
  return text.replace(/\{(\d)\}/g, (_, n) => values[n - 1] ?? "");
}

// The codes officers say on the radio. The meaning in English, as they are used in Leonida.
const CODES = [["10-4", "Received"], ["10-6", "Busy"], ["10-7", "Out of service"], ["10-8", "In service"], ["10-15", "Prisoner in custody"], ["10-20", "Location"],
  ["10-23", "On scene"], ["10-27", "Driver license check"], ["10-28", "Registration check"], ["10-29", "Check for warrants"], ["10-32", "Person with a gun"], ["10-50", "Traffic stop"],
  ["10-52", "Ambulance needed"], ["10-76", "On the way"], ["10-78", "Officer needs help"], ["10-80", "Pursuit"], ["10-97", "Arrived on scene"], ["10-98", "Assignment finished"],
  ["Code 2", "Urgent, no siren"], ["Code 3", "Lights and siren"], ["Code 4", "Scene secure"]];
