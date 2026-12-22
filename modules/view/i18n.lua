-- UI strings for the five store languages (en, ru, tr, de, es).
-- Glyphs must be covered by assets/fonts/main.font (regenerate with node tools/gen_font.js).
local M = {}

M.LANGS = { "en", "ru", "tr", "de", "es" }

local STRINGS = {
	en = {
		LEVEL = "LEVEL {n}",
		LEFT = "{n} LEFT",
		TAP_MATCHING = "TAP MATCHING BUSES!",
		TAP_BUS = "TAP BUS",
		TAP_ANY = "TAP ANY BUS",
		LV = "LV {n}",
		BOOSTER_vip = "VIP",
		BOOSTER_arrange = "SORT",
		BOOSTER_jumble = "MIX",
		COINS = "{n} COINS",
		GET_BOOSTER = "GET {name} ({n} COINS)",
		POPUP_NEW_VIP = "NEW: VIP",
		POPUP_NEW_SORT = "NEW: SORT",
		POPUP_NEW_MIX = "NEW: MIX",
		INFO_VIP_1 = "SEND ANY BUS,",
		INFO_VIP_2 = "EVEN A BLOCKED ONE",
		INFO_SORT_1 = "SEATED PASSENGERS",
		INFO_SORT_2 = "GO FIRST",
		INFO_MIX_1 = "SHUFFLE COLORS",
		INFO_MIX_2 = "OF PARKED BUSES",
		GOT_IT = "GOT IT",
		OUT_OF_SPOTS = "OUT OF SPOTS!",
		RESCUE_FREE = "+1 SLOT  FREE",
		RESCUE_SLOT = "+1 SLOT",
		RESCUE_CLEAR = "CLEAR SPOTS",
		RESCUE_SORT = "SORT QUEUE",
		RESCUE_VIP = "VIP BUS",
		RESTART = "RESTART",
		OFFER_TITLE = "NEED MORE SPOTS?",
		OFFER_SLOT = "+1 PARKING SLOT",
		NO_THANKS = "NO THANKS",
		WATCH_VIDEO = "WATCH A VIDEO",
		CLEAR_WAY = "CLEAR THE WAY!",
		LEVEL_COMPLETE = "LEVEL COMPLETE!",
		COIN_TOAST = "+{n} COINS",
		ONE_SPOT_LEFT = "1 SPOT LEFT!",
		PRAISE_1 = "NICE!",
		PRAISE_2 = "GREAT!",
		PRAISE_3 = "AWESOME!",
		PRAISE_4 = "AMAZING!",
		LEADERBOARD = "LEADERBOARD",
		LEADERBOARD_SUB = "LEVELS COMPLETED",
		LB_LEVELS = "{n} LVL",
		LB_LOADING = "LOADING...",
		LB_EMPTY = "NO RESULTS YET",
		LB_ERROR = "COULD NOT LOAD",
		LB_LOGIN = "SIGN IN",
		LB_PLAYER = "PLAYER",
		CLOSE = "CLOSE",
	},
	ru = {
		LEVEL = "УРОВЕНЬ {n}",
		LEFT = "ОСТАЛОСЬ {n}",
		TAP_MATCHING = "НАЖМИ НА АВТОБУС!",
		TAP_BUS = "ВЫБЕРИ",
		TAP_ANY = "ВЫБЕРИ ЛЮБОЙ АВТОБУС",
		LV = "УР. {n}",
		BOOSTER_vip = "VIP",
		BOOSTER_arrange = "СОРТИРОВКА",
		BOOSTER_jumble = "МИКС",
		COINS = "{n} МОНЕТ",
		GET_BOOSTER = "{name} ЗА {n} МОНЕТ",
		POPUP_NEW_VIP = "НОВОЕ: VIP",
		POPUP_NEW_SORT = "НОВОЕ: СОРТИРОВКА",
		POPUP_NEW_MIX = "НОВОЕ: МИКС",
		INFO_VIP_1 = "ЛЮБОЙ АВТОБУС,",
		INFO_VIP_2 = "ДАЖЕ ЗАБЛОКИРОВАННЫЙ",
		INFO_SORT_1 = "ПАССАЖИРЫ С МЕСТАМИ",
		INFO_SORT_2 = "ПРОЙДУТ ПЕРВЫМИ",
		INFO_MIX_1 = "ПЕРЕМЕШАТЬ ЦВЕТА",
		INFO_MIX_2 = "АВТОБУСОВ НА СТОЯНКЕ",
		GOT_IT = "ПОНЯТНО",
		OUT_OF_SPOTS = "МЕСТА ЗАКОНЧИЛИСЬ!",
		RESCUE_FREE = "+1 МЕСТО БЕСПЛАТНО",
		RESCUE_SLOT = "+1 МЕСТО",
		RESCUE_CLEAR = "ОЧИСТИТЬ МЕСТА",
		RESCUE_SORT = "СОРТИРОВКА",
		RESCUE_VIP = "VIP-АВТОБУС",
		RESTART = "ЗАНОВО",
		OFFER_TITLE = "НУЖНО БОЛЬШЕ МЕСТ?",
		OFFER_SLOT = "+1 МЕСТО",
		NO_THANKS = "НЕТ, СПАСИБО",
		WATCH_VIDEO = "СМОТРЕТЬ ВИДЕО",
		CLEAR_WAY = "ОСВОБОДИ ПУТЬ!",
		LEVEL_COMPLETE = "УРОВЕНЬ ПРОЙДЕН!",
		COIN_TOAST = "+{n} МОНЕТ",
		ONE_SPOT_LEFT = "ОСТАЛОСЬ 1 МЕСТО!",
		PRAISE_1 = "КЛАСС!",
		PRAISE_2 = "ОТЛИЧНО!",
		PRAISE_3 = "СУПЕР!",
		PRAISE_4 = "НЕВЕРОЯТНО!",
		LEADERBOARD = "ЛИДЕРЫ",
		LEADERBOARD_SUB = "ПРОЙДЕНО УРОВНЕЙ",
		LB_LEVELS = "{n} УР.",
		LB_LOADING = "ЗАГРУЗКА...",
		LB_EMPTY = "ПОКА НЕТ РЕЗУЛЬТАТОВ",
		LB_ERROR = "НЕ УДАЛОСЬ ЗАГРУЗИТЬ",
		LB_LOGIN = "ВОЙТИ",
		LB_PLAYER = "ИГРОК",
		CLOSE = "ЗАКРЫТЬ",
	},
	tr = {
		LEVEL = "SEVİYE {n}",
		LEFT = "{n} KALDI",
		TAP_MATCHING = "OTOBÜSE DOKUN!",
		TAP_BUS = "SEÇ",
		TAP_ANY = "HERHANGİ BİR OTOBÜS SEÇ",
		LV = "SV. {n}",
		BOOSTER_vip = "VIP",
		BOOSTER_arrange = "SIRALA",
		BOOSTER_jumble = "KARIŞTIR",
		COINS = "{n} ALTIN",
		GET_BOOSTER = "{name} ({n} ALTIN)",
		POPUP_NEW_VIP = "YENİ: VIP",
		POPUP_NEW_SORT = "YENİ: SIRALA",
		POPUP_NEW_MIX = "YENİ: KARIŞTIR",
		INFO_VIP_1 = "HER OTOBÜSÜ GÖNDER,",
		INFO_VIP_2 = "ENGELLİ OLANI BİLE",
		INFO_SORT_1 = "KOLTUĞU OLANLAR",
		INFO_SORT_2 = "ÖNE GEÇER",
		INFO_MIX_1 = "OTOBÜS RENKLERİNİ",
		INFO_MIX_2 = "KARIŞTIR",
		GOT_IT = "ANLADIM",
		OUT_OF_SPOTS = "YER KALMADI!",
		RESCUE_FREE = "+1 YER ÜCRETSİZ",
		RESCUE_SLOT = "+1 YER",
		RESCUE_CLEAR = "YERLERİ TEMİZLE",
		RESCUE_SORT = "SIRAYI SIRALA",
		RESCUE_VIP = "VIP OTOBÜS",
		RESTART = "YENİDEN",
		OFFER_TITLE = "DAHA FAZLA YER Mİ?",
		OFFER_SLOT = "+1 PARK YERİ",
		NO_THANKS = "VAZGEÇ",
		WATCH_VIDEO = "VİDEO İZLE",
		CLEAR_WAY = "YOLU AÇ!",
		LEVEL_COMPLETE = "SEVİYE TAMAM!",
		COIN_TOAST = "+{n} ALTIN",
		ONE_SPOT_LEFT = "SON 1 YER!",
		PRAISE_1 = "GÜZEL!",
		PRAISE_2 = "HARİKA!",
		PRAISE_3 = "SÜPER!",
		PRAISE_4 = "MUHTEŞEM!",
		LEADERBOARD = "LİDERLER",
		LEADERBOARD_SUB = "TAMAMLANAN SEVİYELER",
		LB_LEVELS = "{n} SV.",
		LB_LOADING = "YÜKLENİYOR...",
		LB_EMPTY = "HENÜZ SONUÇ YOK",
		LB_ERROR = "YÜKLENEMEDİ",
		LB_LOGIN = "GİRİŞ YAP",
		LB_PLAYER = "OYUNCU",
		CLOSE = "KAPAT",
	},
	de = {
		LEVEL = "LEVEL {n}",
		LEFT = "NOCH {n}",
		TAP_MATCHING = "TIPP AUF DEN BUS!",
		TAP_BUS = "WÄHLE BUS",
		TAP_ANY = "WÄHLE EINEN BUS",
		LV = "LV {n}",
		BOOSTER_vip = "VIP",
		BOOSTER_arrange = "SORTIEREN",
		BOOSTER_jumble = "MISCHEN",
		COINS = "{n} MÜNZEN",
		GET_BOOSTER = "{name} ({n} MÜNZEN)",
		POPUP_NEW_VIP = "NEU: VIP",
		POPUP_NEW_SORT = "NEU: SORTIEREN",
		POPUP_NEW_MIX = "NEU: MISCHEN",
		INFO_VIP_1 = "SCHICK JEDEN BUS,",
		INFO_VIP_2 = "AUCH WENN BLOCKIERT",
		INFO_SORT_1 = "FAHRGÄSTE MIT PLATZ",
		INFO_SORT_2 = "GEHEN VOR",
		INFO_MIX_1 = "FARBEN GEPARKTER",
		INFO_MIX_2 = "BUSSE MISCHEN",
		GOT_IT = "ALLES KLAR",
		OUT_OF_SPOTS = "KEIN PLATZ MEHR!",
		RESCUE_FREE = "+1 PLATZ GRATIS",
		RESCUE_SLOT = "+1 PLATZ",
		RESCUE_CLEAR = "PLÄTZE FREIMACHEN",
		RESCUE_SORT = "SORTIEREN",
		RESCUE_VIP = "VIP-BUS",
		RESTART = "NEUSTART",
		OFFER_TITLE = "MEHR PLÄTZE?",
		OFFER_SLOT = "+1 PARKPLATZ",
		NO_THANKS = "NEIN DANKE",
		WATCH_VIDEO = "VIDEO ANSEHEN",
		CLEAR_WAY = "WEG FREI MACHEN!",
		LEVEL_COMPLETE = "LEVEL GESCHAFFT!",
		COIN_TOAST = "+{n} MÜNZEN",
		ONE_SPOT_LEFT = "NUR NOCH 1 PLATZ!",
		PRAISE_1 = "SCHÖN!",
		PRAISE_2 = "SUPER!",
		PRAISE_3 = "STARK!",
		PRAISE_4 = "FANTASTISCH!",
		LEADERBOARD = "RANGLISTE",
		LEADERBOARD_SUB = "ABGESCHLOSSENE LEVEL",
		LB_LEVELS = "{n} LVL",
		LB_LOADING = "LÄDT...",
		LB_EMPTY = "NOCH KEINE ERGEBNISSE",
		LB_ERROR = "KONNTE NICHT LADEN",
		LB_LOGIN = "ANMELDEN",
		LB_PLAYER = "SPIELER",
		CLOSE = "SCHLIESSEN",
	},
	es = {
		LEVEL = "NIVEL {n}",
		LEFT = "{n} POR SALIR",
		TAP_MATCHING = "¡TOCA UN AUTOBÚS!",
		TAP_BUS = "TOCA BUS",
		TAP_ANY = "ELIGE CUALQUIER BUS",
		LV = "NV. {n}",
		BOOSTER_vip = "VIP",
		BOOSTER_arrange = "ORDENAR",
		BOOSTER_jumble = "MEZCLAR",
		COINS = "{n} MONEDAS",
		GET_BOOSTER = "{name} ({n} MONEDAS)",
		POPUP_NEW_VIP = "NUEVO: VIP",
		POPUP_NEW_SORT = "NUEVO: ORDENAR",
		POPUP_NEW_MIX = "NUEVO: MEZCLAR",
		INFO_VIP_1 = "ENVÍA CUALQUIER BUS,",
		INFO_VIP_2 = "AUNQUE ESTÉ BLOQUEADO",
		INFO_SORT_1 = "PASAJEROS CON ASIENTO",
		INFO_SORT_2 = "VAN PRIMERO",
		INFO_MIX_1 = "MEZCLA COLORES DE",
		INFO_MIX_2 = "BUSES APARCADOS",
		GOT_IT = "ENTENDIDO",
		OUT_OF_SPOTS = "¡NO HAY PLAZAS!",
		RESCUE_FREE = "+1 PLAZA GRATIS",
		RESCUE_SLOT = "+1 PLAZA",
		RESCUE_CLEAR = "LIBERAR PLAZAS",
		RESCUE_SORT = "ORDENAR COLA",
		RESCUE_VIP = "BUS VIP",
		RESTART = "REINICIAR",
		OFFER_TITLE = "¿MÁS PLAZAS?",
		OFFER_SLOT = "+1 PLAZA",
		NO_THANKS = "NO, GRACIAS",
		WATCH_VIDEO = "VER UN VIDEO",
		CLEAR_WAY = "¡DESPEJA EL CAMINO!",
		LEVEL_COMPLETE = "¡NIVEL SUPERADO!",
		COIN_TOAST = "+{n} MONEDAS",
		ONE_SPOT_LEFT = "¡QUEDA 1 PLAZA!",
		PRAISE_1 = "¡BIEN!",
		PRAISE_2 = "¡GENIAL!",
		PRAISE_3 = "¡INCREÍBLE!",
		PRAISE_4 = "¡BRUTAL!",
		LEADERBOARD = "CLASIFICACIÓN",
		LEADERBOARD_SUB = "NIVELES SUPERADOS",
		LB_LEVELS = "{n} NV.",
		LB_LOADING = "CARGANDO...",
		LB_EMPTY = "AÚN NO HAY RESULTADOS",
		LB_ERROR = "NO SE PUDO CARGAR",
		LB_LOGIN = "INICIAR SESIÓN",
		LB_PLAYER = "JUGADOR",
		CLOSE = "CERRAR",
	},
}

local current = "en"

local function supported(lang)
	if not lang then return nil end
	lang = string.lower(string.sub(tostring(lang), 1, 2))
	if STRINGS[lang] then return lang end
	return nil
end

function M.set(lang)
	current = supported(lang) or "en"
	return current
end

function M.get_language()
	return current
end

-- Language order for the dev/screenshot override: bus.lang=ru
function M.detect()
	if sys and sys.get_config_string then
		local forced = sys.get_config_string("bus.lang", "")
		if supported(forced) then
			current = supported(forced)
			return current
		end
	end
	local ok, bridge = pcall(require, "bridge.bridge")
	if ok and bridge and bridge.platform and bridge.platform.language then
		local ok_lang, lang = pcall(bridge.platform.language)
		if ok_lang and supported(lang) then
			current = supported(lang)
			return current
		end
	end
	if sys and sys.get_sys_info then
		local info = sys.get_sys_info()
		local lang = supported(info and info.device_language) or supported(info and info.language)
		if lang then
			current = lang
			return current
		end
	end
	current = "en"
	return current
end

function M.get(key, params)
	local text = (STRINGS[current] and STRINGS[current][key]) or STRINGS.en[key] or key
	if params then
		for k, v in pairs(params) do
			text = string.gsub(text, "{" .. k .. "}", function() return tostring(v) end)
		end
	end
	return text
end

return M
