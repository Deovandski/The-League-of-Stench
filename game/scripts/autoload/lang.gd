extends Node
## The game's language. English is the original; the other 14 are AI translations, the same languages as the
## website (site.config.json). Translations live in game/i18n/:
##   <code>.json        the game's own text, translated by tools/game_i18n.py's todo/apply loop
##   site/<code>.json   text the website already translates (hero cards, lore, credits), copied from
##                      content/i18n/ by `python3 tools/game_i18n.py sync` (generated: don't edit)
##   languages.json     the languages and their names in their own script (generated too)
## Godot looks every string up by its English (tr("Play")), and Labels and Buttons translate themselves.
##
## The first language: the one the player picked in Settings (saved); else, on the web, the language of the
## website page they came from (/ja/ → Japanese) or ?lang=ja; else the device's language; else English.

signal changed

const DIR := "res://i18n/"
## Fonts for letters Comic Relief doesn't have (tools/game_i18n.py fonts makes them, cut down to the letters the
## game uses). Noto Sans (accents for Vietnamese, arrows) is always on: it is about as tall as Comic Relief.
## A script's font goes on only for its own language, because Godot makes every line as tall as the tallest
## font in the list (Arabic's would stretch English).
const FONT_DIR := "res://fonts/noto/"
const ALWAYS_FONT := "NotoSans"
const SCRIPT_FONTS := {"ja": "NotoSansJP", "zh": "NotoSansSC", "ko": "NotoSansKR", "ar": "NotoSansArabic",
	"th": "NotoSansThai", "hi": "NotoSansDevanagari"}

var code := "en"
## [{code, name}], English first.
var languages: Array = []
var _fonts := {}


func _ready() -> void:
	var f := FileAccess.open(DIR + "languages.json", FileAccess.READ)
	languages = JSON.parse_string(f.get_as_text()) if f else [{"code": "en", "name": "English"}]
	for l in languages:
		var c := str(l["code"])
		if c == "en":
			continue
		var t := Translation.new()
		t.locale = c
		for path in [DIR + "site/" + c + ".json", DIR + c + ".json"]:
			var file := FileAccess.open(path, FileAccess.READ)
			if file == null:
				continue
			var d = JSON.parse_string(file.get_as_text())
			if typeof(d) == TYPE_DICTIONARY:
				for en in d:
					if str(en).begins_with("_"):
						continue
					var tx := str(d[en])
					if tx != "":
						t.add_message(str(en), tx)
		TranslationServer.add_translation(t)
	set_language(_first_language(), false)


func has(c: String) -> bool:
	for l in languages:
		if str(l["code"]) == c:
			return true
	return false


func name_of(c: String) -> String:
	for l in languages:
		if str(l["code"]) == c:
			return str(l["name"])
	return c


## Switches the language (and the fonts). save=false for the automatic first pick, so a later visit from
## another language's page still follows it.
func set_language(c: String, save := true) -> void:
	if not has(c):
		c = "en"
	code = c
	TranslationServer.set_locale(c)
	_set_fonts(c)
	if save:
		SaveManager.set_lang(c)
	changed.emit()


## A string in the current language, for code that isn't a Node (static functions).
func t(text: String) -> String:
	return TranslationServer.translate(text)


func _first_language() -> String:
	var saved := SaveManager.lang()
	if saved != "" and has(saved):
		return saved
	var dev := str(Router.params.get("lang", "")) if Router else ""
	if dev != "" and has(dev):
		return dev
	if OS.has_feature("web"):
		# ?lang=ja, else the website page the player came from (same site), else the browser's language
		var js := "(function(){try{var q=new URLSearchParams(location.search).get('lang');if(q)return q;}catch(e){}" \
			+ "try{var r=new URL(document.referrer);if(r.origin===location.origin){var m=r.pathname.match(/\\/([a-z]{2})\\/(?:[a-z-]+\\/)?$/);return m?m[1]:'en';}}catch(e){}" \
			+ "return (navigator.language||'en').slice(0,2).toLowerCase();})()"
		var from_web = JavaScriptBridge.eval(js, true)
		if from_web is String and has(from_web):
			return from_web
	var device := OS.get_locale_language()
	return device if has(device) else "en"


func _font(file: String) -> Font:
	if not _fonts.has(file):
		var path := FONT_DIR + file + ".ttf"
		_fonts[file] = load(path) if ResourceLoader.exists(path) else null
	return _fonts[file]


func _set_fonts(c: String) -> void:
	for pair in [[UiTheme.FONT, ""], [UiTheme.FONT_BOLD, "-Bold"]]:
		var list: Array[Font] = []
		var names: Array = [ALWAYS_FONT]
		if SCRIPT_FONTS.has(c):
			names.push_front(SCRIPT_FONTS[c])
		for n in names:
			var f := _font(str(n) + str(pair[1]))
			if f:
				list.append(f)
		(pair[0] as FontFile).fallbacks = list
