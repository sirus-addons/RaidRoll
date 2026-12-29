

if (GetLocale() == "ruRU") then

RAIDROLL_LOCALE["10_Sec_Announce_Winner"] = "10 сек + Анонс победителя"
RAIDROLL_LOCALE["added_to_marking_list"] = "добавлена метка в список."
RAIDROLL_LOCALE["All_marks_cleared"] = "Все метки очищены"
RAIDROLL_LOCALE["Allow_all_rolls"] = "Все броски (р.п. 1-50)"
RAIDROLL_LOCALE["Allow_Extra_Rolls"] = "Разрешить доп. броски"
RAIDROLL_LOCALE["All_saved_rolls_cleared"] = "Все сохранённые броски очищены"
RAIDROLL_LOCALE["Announce_winner_to_guild"] = "Объявлять в гильдию" -- Needs review
RAIDROLL_LOCALE["Are_You_Sure"] = "Вы уверены что хотите отдать %s игроку %s?"
RAIDROLL_LOCALE["Auto_Announce_Count"] = "Автоматическое объявление броска"
RAIDROLL_LOCALE["Auto_Close_Window"] = "Авто-закрыть окно"
RAIDROLL_LOCALE["Automatically_open_window_when_new_loot_is_found"] = "Автоматически открывает окно при обнаружении новой добычи"
RAIDROLL_LOCALE["Awaiting Rolls"] = "Ожидается розыгрыш"
RAIDROLL_LOCALE["Award"] = "Награда %s"
RAIDROLL_LOCALE["BARTOOLTIP"] = [=[Raid Roll
	
	Левый клик - показать окно
	Правый клик - показать опции
	
	Alt+Левый клик - показать окно отслеживания бросков]=]
RAIDROLL_LOCALE["Cancel"] = "Отмена"
RAIDROLL_LOCALE["Catch_Unannounced_Rolls"] = "Броски без объявлений"
RAIDROLL_LOCALE["Clear"] = "Очистить"
RAIDROLL_LOCALE["Clear_all_marks"] = "Очистить все метки?"
RAIDROLL_LOCALE["Clear_all_saved_roll_memory"] = "Очистить все сохранённые броски?"
RAIDROLL_LOCALE["Clear_Data"] = "Очистить"
RAIDROLL_LOCALE["Clear_Marks"] = "Очистить метки"
RAIDROLL_LOCALE["Clear_Rolls"] = "Очистить броски"
-- RAIDROLL_LOCALE["Displaying_Loots_for"] = ""
RAIDROLL_LOCALE["Enable_Alt_Mode"] = "Включить режим твинков"
RAIDROLL_LOCALE["Enable_EPGP_mode"] = "Включить EPGP мод"
RAIDROLL_LOCALE["Enable_threshold_levels"] = "Включение порогового уровня"
-- RAIDROLL_LOCALE["Everyone_is_here"] = ""
RAIDROLL_LOCALE["Finish_Early"] = "Закончить досрочно"
RAIDROLL_LOCALE["Finishing_Rolling_Early"] = "Розыгрыш закончен досрочно"
RAIDROLL_LOCALE["General_Settings"] = "Общие настройки"
RAIDROLL_LOCALE["Give_Higher_Ranks_Priority"] = "Дать наивысший приоритет"
RAIDROLL_LOCALE["Give_to"] = "Отдать"
RAIDROLL_LOCALE["Guild_Rank"] = "Ранг в Гильдии"
RAIDROLL_LOCALE["HELP1"] = "|cFFC41F3BRaid Roll - команды:"
RAIDROLL_LOCALE["HELP10"] = "|cFFFFF569/rr enable - включить отслеживание"
RAIDROLL_LOCALE["HELP11"] = "|cFFFFF569/rr mark [Имя или RollerID*] - помечает бросателя меткой"
RAIDROLL_LOCALE["HELP12"] = "|cFFFFF569/rr unmark [Имя или RollerID*] - убирает с бросателя метку"
RAIDROLL_LOCALE["HELP13"] = "|cFFFFF569*RollerID это число, которое в настоящее время отображается рядом с именем игрока в окне"
RAIDROLL_LOCALE["HELP14"] = "|cFFFF7D0A(Прочие команды)"
RAIDROLL_LOCALE["HELP15"] = "|cFFFFF569/rr loot - показать или скрыть окно отслеживания добычи"
RAIDROLL_LOCALE["HELP16"] = "|cFFFFF569/rr options - открыть или закрыть настройки"
RAIDROLL_LOCALE["HELP17"] = "|cFFFFF569/rr toggle - показать или скрыть окно отслеживания бросков"
RAIDROLL_LOCALE["HELP18"] = "|cFFFFF569/rr reset - вернуть окно бросков в центр экрана"
RAIDROLL_LOCALE["HELP19"] = "|cFFFFF569/rr unan - включить или выключить учёт бросков без объявления"
RAIDROLL_LOCALE["HELP20"] = "|cFFFFF569/rr all - включить или выключить учёт всех бросков (не только 1-100)"
RAIDROLL_LOCALE["HELP21"] = "|cFFFFF569/rr epgp - включить или выключить режим EPGP"
RAIDROLL_LOCALE["HELP22"] = "|cFFFFF569/rr zone - сообщить в рейд, кто в другой зоне или дальше 28 м"
RAIDROLL_LOCALE["HELP2"] = "|cFF2459FF(Розыгрыш в рейде)"
RAIDROLL_LOCALE["HELP3"] = "|cFF69CCF0/rr - розыгрыш по списку рейда"
RAIDROLL_LOCALE["HELP4"] = "|cFF69CCF0/rr [ссылка] - розыгрыш (со ссылкой на предмет в объявлении победителя)"
RAIDROLL_LOCALE["HELP5"] = "|cFF69CCF0/rr re - перерозыгрыш"
RAIDROLL_LOCALE["HELP6"] = "|cFF69CCF0/rr re [ссылка] - перерозыгрыш (со ссылкой на предмет в объявлении победителя)"
RAIDROLL_LOCALE["HELP7"] = "|cFFFF7D0A(Отслеживание бросков)"
RAIDROLL_LOCALE["HELP8"] = "|cFFFFF569/rr show - показать окно отслеживания бросков"
RAIDROLL_LOCALE["HELP9"] = "|cFFFFF569/rr disable - отключить отслеживание"
-- RAIDROLL_LOCALE["ID_Name"] = ""
RAIDROLL_LOCALE["item_not_found"] = "не найден. Убедитесь, что окно добычи открыто."
RAIDROLL_LOCALE["Group_Required"] = "Сначала вступите в группу или рейд."
RAIDROLL_LOCALE["Roster_Changed"] = "Состав группы изменился. Запустите розыгрыш заново."
RAIDROLL_LOCALE["Loot_Changed"] = "Проверьте предмет, получателя и права распорядителя добычи."
RAIDROLL_LOCALE["Link_Loot"] = "Показать"
RAIDROLL_LOCALE["Looter_Name"] = "Открыл добычу:"
RAIDROLL_LOCALE["Loots"] = "Предметов:"
-- RAIDROLL_LOCALE["Mark"] = ""
RAIDROLL_LOCALE["Marking_list_cleared"] = "Список меток очищен!"
-- RAIDROLL_LOCALE["Mark_Them"] = ""
RAIDROLL_LOCALE["Mob"] = "Моб:"
-- RAIDROLL_LOCALE["Multiroll_by"] = ""
RAIDROLL_LOCALE["Multi_Rollers"] = "Ловить повторные броски"
RAIDROLL_LOCALE["New_ID"] = "Новый ID"
RAIDROLL_LOCALE["No"] = "Нет"
RAIDROLL_LOCALE["No_countdown"] = "Без отсчета"
RAIDROLL_LOCALE["No_Item"] = "Нет предмета"
RAIDROLL_LOCALE["Not_in_Guild"] = "Не в гильдии"
-- RAIDROLL_LOCALE["Not_Sure"] = ""
RAIDROLL_LOCALE["No_Winner"] = "Нет победителя"
RAIDROLL_LOCALE["No_winner_for"] = "Никто не выиграл %s."
RAIDROLL_LOCALE["Number not required"] = "Число не обязательно"
RAIDROLL_LOCALE["Options"] = "Настройки"
RAIDROLL_LOCALE["OPTIONSTITLE"] = "Настройки меню"
-- RAIDROLL_LOCALE["Players_28_yd_from_me"] = ""
-- RAIDROLL_LOCALE["Players_in_another_zone"] = ""
-- RAIDROLL_LOCALE["Possibly"] = ""
RAIDROLL_LOCALE["Priorities"] = "Дать доп. приоритет:"
RAIDROLL_LOCALE["Priority"] = "Приоритет"
RAIDROLL_LOCALE["RaidRoll_AnnounceWinnerButton"] = "Объявить победителя" -- Needs review
RAIDROLL_LOCALE["RaidRollCheckBox_ExtraRolls_panel"] = "Позволяет отслеживать несколько\nбросков одного игрока.\n(Доп. броски выделяются голубым цветом)\n\nРекомендуется: Выкл"
RAIDROLL_LOCALE["RaidRollCheckBox_ShowRanks_panel"] = [=[Показать игрока звание в гильдии
рядом с его именем.

Рекомендуется: Выкл]=]
RAIDROLL_LOCALE["Raid_Roll_Display_Settings"] = "Показ настроек"
RAIDROLL_LOCALE["Raid_Roll_EPGP_Settings"] = "EPGP настройки"
-- RAIDROLL_LOCALE["Raid_Rolling"] = ""
-- RAIDROLL_LOCALE["Raid_Rolling_for"] = ""
RAIDROLL_LOCALE["Raid_Roll_Misc_Settings"] = "Прочие настройки"
RAIDROLL_LOCALE["Receive_loot_messages_from_guild"] = "Получение сообщений о добыче из гильдии. (Рекомендуется выкл)"
RAIDROLL_LOCALE["removed_from_marking_list"] = "убрана метка из списка."
-- RAIDROLL_LOCALE["Re_Rolling"] = ""
-- RAIDROLL_LOCALE["Re_Rolling_for"] = ""
RAIDROLL_LOCALE["Rolling_Ends_in_10_Sec"] = "Розыгрыш закончится через 10 секунд"
RAIDROLL_LOCALE["Rolling_Ends_in_5_Sec"] = "Розыгрыш закончится через 5 секунд"
RAIDROLL_LOCALE["RR_Enable3Messages"] = "Режим трёх сообщений"
RAIDROLL_LOCALE["RR_Frame_WotLK_Dung_Only"] = "Если включено, информация о добыче\nбудет отправляться только из рейдов WotLK.\n\nРекомендуется: Вкл"
RAIDROLL_LOCALE["RR_Loot_LinkLootButton"] = "Показать рейду добычу с босса" -- Needs review
RAIDROLL_LOCALE["RR_RollCheckBox_AllRolls_panel"] = [=[Если включено, будут показаны все броски.
Если выключено, будут показаны только броски 1-100.

Рекомендуем: Выкл]=]
RAIDROLL_LOCALE["RR_RollCheckBox_Auto_Announce"] = [=[Автоматически будет объявляться
остаток времени (10 - 5 секунд),
и после истечения времени 
автоматически объявлять победителя .

Рекомендуем: Выкл]=]
RAIDROLL_LOCALE["RR_RollCheckBox_Auto_Close"] = [=[Автоматически закрытие окна бросков,
после отдачи добычи победителю/игроку.

Рекомендуем: Выкл]=] -- Needs review
RAIDROLL_LOCALE["RR_RollCheckBox_Enable_Alt_Mode"] = "Показывает значение PR основного персонажа,\nесли в рейде обнаружен твин.\n(У твина в офицерской заметке вместо\nзначений EP и GP указано имя основного)\n\nРекомендуется: Выкл"
RAIDROLL_LOCALE["RR_RollCheckBox_EPGPMode_panel"] = "Для определения победителя вместо броска\nиспользуется значение PR игрока.\n(Для гильдий, использующих аддон EPGP)\n\nРекомендуется: Выкл"
RAIDROLL_LOCALE["RR_RollCheckBox_EPGPThreshold_panel"] = "Игроки со значением PR ниже порога\nполучают меньший приоритет.\n(Игроки выше порога всегда выигрывают)\n\nРекомендуется: Вкл"
RAIDROLL_LOCALE["RR_RollCheckBox_GuildAnnounce"] = [=[Оповещать о победителе в канал гильдии.
(оповещается также и рейд)

Рекомендуем: Выкл]=]
RAIDROLL_LOCALE["RR_RollCheckBox_GuildAnnounce_Officer"] = [=[Использовать офицерский канал вместо канала гильдии.

Рекомендуем: Выкл]=]
RAIDROLL_LOCALE["RR_RollCheckBox_Multi_Rollers"] = "Сообщает в чат, когда игрок делает\nповторный бросок.\n\nРекомендуется: Выкл"
RAIDROLL_LOCALE["RR_RollCheckBox_No_countdown"] = [=[Удаляет 10 секундный отсчет, после
нажатия на окончание розыгрыша.

Рекомендуется: Выкл]=]
RAIDROLL_LOCALE["RR_RollCheckBox_Num_Not_Req"] = "Если включено, после команды !bid\nчисло указывать не обязательно.\nПо умолчанию будет 0.\n\nРекомендуется: Выкл"
RAIDROLL_LOCALE["RR_RollCheckBox_ShowClassColors_panel"] = [=[Окрашивать имена игроков в
соответствии с их классом.
(пример:. Шаман - синим, паладин - розовый)

Рекомендуется: Вкл]=]
RAIDROLL_LOCALE["RR_RollCheckBox_ShowGroupNumber_panel"] = [=[Показать номер группы игрока
рядом с его именем.

Рекомендуется: Выкл]=]
RAIDROLL_LOCALE["RR_RollCheckBox_Track_Bids"] = "Отслеживает ставки игроков на добычу.\nСтавка имеет вид !bid <число>,\nнапример !bid 55.\nУчитываются и личные сообщения.\n\nРекомендуется: Выкл"
RAIDROLL_LOCALE["RR_RollCheckBox_Track_EPGPSays"] = "Следит в чате за фразой !epgp.\nЕсли она найдена, для этого игрока\nзасчитывается бросок 1 (1-100).\nУчитываются и личные сообщения.\n\nРекомендуется: Выкл"
RAIDROLL_LOCALE["RR_RollCheckBox_Unannounced_panel"] = "Позволяет отслеживать броски, даже если\nникто не объявил розыгрыш предмета.\n\nРекомендуется: Выкл"
RAIDROLL_LOCALE["RR_Roll_RollButton"] = "Сделать бросок 1-100"
RAIDROLL_LOCALE["RR_WotLK_Dung_Only"] = "Только рейды WotLK"
RAIDROLL_LOCALE["Set_Extra_Rank_Width"] = "Добавить ширину ранга"
RAIDROLL_LOCALE["Set_Msg1"] = "Назначить первое сообщение"
RAIDROLL_LOCALE["Set_Msg2"] = "Назначить второе сообщение"
RAIDROLL_LOCALE["Set_Msg3"] = "Назначить третье сообщение"
RAIDROLL_LOCALE["Set_Rolling_Time"] = "Время розыгрыша"
RAIDROLL_LOCALE["Set_Scale"] = "Размер окна отслеживания бросков"
RAIDROLL_LOCALE["Show_Class_Colors"] = "Показать цвета классов"
RAIDROLL_LOCALE["Show_Group_Beside_Name"] = "Показать номер групп"
RAIDROLL_LOCALE["Show_Rank_Beside_Name"] = "Показать ранг рядом с ником"
RAIDROLL_LOCALE["Track_Bids"] = "Отслеживать !bid"
RAIDROLL_LOCALE["Track_EPGPSays"] = "Отслеживать !epgp в чате"
RAIDROLL_LOCALE["Use_Item_Brackets"] = "Для оповещения со ссылкой на предмет используйте [item]  (пример: Разыгрывается [item] на основной спек)"
RAIDROLL_LOCALE["Use_officer_channel"] = "Исп. канал офицеров"
-- RAIDROLL_LOCALE["Wins"] = ""
RAIDROLL_LOCALE["won_item_PR_value"] = "%s выиграл(а) %s. PR: %s"
RAIDROLL_LOCALE["won_item_with"] = "%s выиграл(а) %s выбросив %s."
RAIDROLL_LOCALE["won_PR_value"] = "%s выиграл(а). PR: %s"
RAIDROLL_LOCALE["won_with"] = "%s выиграл(а) выбросив %s."
RAIDROLL_LOCALE["Yes"] = "Да"


end 