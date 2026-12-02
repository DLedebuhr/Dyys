class_name CatalogoItensOphelia
extends Resource

@export var itens: Array[DadosItemOphelia] = []

# Flores murchas são representações descartáveis das flores originais.
# Elas reutilizam a arte e não exigem novos recursos na pasta Assets.
var _itens_murchos: Dictionary = {}

# Encontrar a definição de um item
# ---------------------
# Centraliza nomes, imagens e regras sem depender do texto exibido na interface.
func obter(id: StringName) -> DadosItemOphelia:

	var texto := String(id)
	if texto.begins_with("Murcha_"):
		if _itens_murchos.has(id):
			return _itens_murchos[id]
		var original := obter(StringName(texto.trim_prefix("Murcha_")))
		if original == null or original.tipo != DadosItemOphelia.Tipo.FLOR:
			return null
		var murcho := DadosItemOphelia.new()
		murcho.id = id
		murcho.nome = original.nome + " (murcha)"
		murcho.icone = original.icone
		murcho.imagem_informacao = original.imagem_informacao
		murcho.descricao = "Esta flor murchou. Não pode ser encapsulada; descarte-a na lixeira."
		murcho.subtitulo = "FLOR MURCHA"
		murcho.tipo = DadosItemOphelia.Tipo.FLOR_MURCHA
		murcho.especie = original.especie
		murcho.estacao = original.estacao
		_itens_murchos[id] = murcho
		return murcho

	for item in itens:

		if item != null and item.id == id:

			return item

	return null

# Carregar os ícones da pasta escolhida
# ---------------------
# Preserva ícones manuais e procura os nomes InventarioFlor, InventarioCapsulaFlor e demais variantes.
func carregar_icones(pasta: String) -> void:

	if not DirAccess.dir_exists_absolute(pasta):

		return

	var arquivos: Dictionary = {}

	for arquivo in DirAccess.get_files_at(pasta):

		if arquivo.get_extension().to_lower() in ["png", "webp", "svg", "jpg", "jpeg"]:

			arquivos[arquivo.get_basename()] = pasta.path_join(arquivo)

	for item in itens:

		if item != null and item.icone == null and arquivos.has(item.arquivo_icone):

			item.icone = load(arquivos[item.arquivo_icone]) as Texture2D
