class_name FundoHoloPaletas
extends RefCounted
## PALETAS do fundo de verão holográfico. TODAS as cores de cada paleta ficam neste arquivo (um único lugar).
## Escolha no Inspector de FundoVeraoHolografico > Paleta.
##
##  ORIGINAL            : usa as cores dos grupos do Inspector (padrões aprovados = original(), abaixo). Nada muda.
##  VERAO_ROXO_LARANJA  : só A33079 (roxo) + AD2062 (segundo roxo) + FC973B (laranja) da paleta de 6 cores. SEM amarelo.
##  AZUL_ROXO           : azuis da referência de céu (img. azul/lilás) + roxo B94D92 da paleta + 5F608C da Ophelia.
##  AZUL                : azuis da referência de cumulus (357EC4 ... DAEFFC) + 5F608C da Ophelia, com lilás sutil.
##
## Referências usadas (hex):
##   Paleta de 6 cores do jogo ....... FFC661 FC973B F46039 C00034 AD2062 A33079  /  FED48A FEA666 FA7959 DF3546 D34D8C B94D92
##   Ophelia (azul-violeta) .......... 5F608C 363761 242542 121222   (verdes ABD3C8 68B09C 4F9682 3D7565 2C5348 não entram no céu)
##   Céu azul e lilás (referência 1) . 598DFB 7C95F8 86A5FB 9DACF8 AFBDFA B5ACF4 C7BDF8 CCC9F9 D4DAF8 E7F2FA
##   Cumulus azul (referência 2) ..... 3681C6 3C8BCF 4892D1 60A6DC 83BDEA 86C4F0 9FCAEF BADBF7 DAEFFC
## Cores intermediárias são SEMPRE derivadas destas (mistura entre duas cores de referência ou com branco).
enum PaletaCeu { ORIGINAL, VERAO_ROXO_LARANJA, AZUL_ROXO, AZUL }

const NOMES: Array[String] = ["Original", "Verão roxo e laranja", "Azul e roxo", "Azul"]

# Mistura de duas cores (hex sem #)
# ---------------------
# Cor intermediária derivada de duas cores de referência.
static func _m(a: String, b: String, t: float) -> Color:

	return Color(a).lerp(Color(b), t)

# Original
# ---------------------
# Valores da paleta ORIGINAL (iguais aos padrões do Inspector). Serve de referência e de teste.
static func original() -> Dictionary:

	return {
		"base": [Color("A33079"), Color("B94D92"), Color("D34D8C"), Color("FA7959"), Color("FC973B"), Color("FED48A")],
		"pincelada_a": Color("D34D8C"), "pincelada_b": Color("FFC661"),
		"luz_nucleo": Color("FFFFFF"), "luz_halo": Color("FED48A"), "luz_borda": Color("FEA666"),
		"holo": [Color("D34D8C"), Color("B94D92"), Color("FFC661"), Color("FC973B")],
		"brilhos": [Color("FFFFFF"), Color("FED48A"), Color("FFC661"), Color("FEA666")],
		"nuvem_frente": Color("FFEFD3"), "nuvem_fundo": Color("F09E99"),
	}

# Obter paleta
# ---------------------
# Dicionário de cores da paleta escolhida. Para ORIGINAL devolve vazio (o fundo usa as cores do Inspector).
static func obter(paleta: int) -> Dictionary:

	match paleta:

		PaletaCeu.VERAO_ROXO_LARANJA:

			return _verao_roxo_laranja()

		PaletaCeu.AZUL_ROXO:

			return _azul_roxo()

		PaletaCeu.AZUL:

			return _azul()

	return {}

# Verão roxo e laranja
# ---------------------
# Roxo A33079 e AD2062 (segundo roxo, profundidade) + laranja FC973B. Sem amarelo: o brilho do horizonte é laranja claro.
static func _verao_roxo_laranja() -> Dictionary:

	return {
		"base": [Color("A33079"), _m("A33079", "AD2062", 0.6), _m("AD2062", "FC973B", 0.38), _m("AD2062", "FC973B", 0.72), Color("FC973B"), _m("FC973B", "FFFFFF", 0.32)],
		"pincelada_a": Color("AD2062"), "pincelada_b": Color("FC973B"),
		"luz_nucleo": Color("FFFFFF"), "luz_halo": _m("FC973B", "FFFFFF", 0.55), "luz_borda": Color("FC973B"),
		"holo": [Color("A33079"), Color("AD2062"), Color("FC973B"), _m("A33079", "FFFFFF", 0.6)],
		"brilhos": [Color("FFFFFF"), _m("FC973B", "FFFFFF", 0.6), _m("A33079", "FFFFFF", 0.6), Color("FFFFFF")],
		"nuvem_frente": _m("FC973B", "FFFFFF", 0.72), "nuvem_fundo": _m("A33079", "FFFFFF", 0.5),
	}

# Azul e roxo
# ---------------------
# Azuis da referência 1 (azul/lilás), 5F608C da Ophelia no alto e o roxo B94D92 da paleta do jogo no horizonte.
static func _azul_roxo() -> Dictionary:

	return {
		"base": [_m("5F608C", "7C95F8", 0.55), Color("7C95F8"), Color("AFBDFA"), Color("C7BDF8"), _m("C7BDF8", "B94D92", 0.42), _m("B94D92", "E7F2FA", 0.55)],
		"pincelada_a": Color("C7BDF8"), "pincelada_b": _m("B94D92", "FFFFFF", 0.35),
		"luz_nucleo": Color("FFFFFF"), "luz_halo": Color("E7F2FA"), "luz_borda": Color("C7BDF8"),
		"holo": [Color("B5ACF4"), Color("86A5FB"), Color("E7F2FA"), _m("B94D92", "FFFFFF", 0.45)],
		"brilhos": [Color("FFFFFF"), Color("E7F2FA"), Color("C7BDF8"), Color("AFBDFA")],
		"nuvem_frente": _m("E7F2FA", "FFFFFF", 0.55), "nuvem_fundo": Color("B5ACF4"),
	}

# Azul
# ---------------------
# Gradiente de azuis da referência 2 (cumulus), levemente suavizado em direção ao 5F608C da Ophelia; lilás só como reflexo sutil.
static func _azul() -> Dictionary:

	return {
		"base": [_m("3681C6", "5F608C", 0.22), Color("4892D1"), Color("60A6DC"), Color("83BDEA"), Color("BADBF7"), Color("DAEFFC")],
		"pincelada_a": Color("60A6DC"), "pincelada_b": Color("9FCAEF"),
		"luz_nucleo": Color("FFFFFF"), "luz_halo": Color("DAEFFC"), "luz_borda": Color("9FCAEF"),
		"holo": [Color("86C4F0"), Color("C7BDF8"), Color("DAEFFC"), Color("BADBF7")],
		"brilhos": [Color("FFFFFF"), Color("DAEFFC"), Color("BADBF7"), Color("C7BDF8")],
		"nuvem_frente": _m("DAEFFC", "FFFFFF", 0.55), "nuvem_fundo": _m("9FCAEF", "5F608C", 0.18),
	}
