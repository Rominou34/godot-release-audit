@tool
extends RefCounted

const MESSAGES := {
	"en": {
		"invalid_scene_type_rule": "Invalid scene type rule '{rule}': expected Class.property and a known class name.",
		"stale_resource_property": "Serialized property {class_name}.{property} is not declared by the resource script. Check whether it was renamed or removed.",
		"scene_root_type": "{class_name}.{property} refers to {scene}, whose root is not {expected}.",
		"missing_signal_node": "Signal connection references missing node '{node}'.",
		"missing_signal": "Node '{node}' ({type}) has no signal '{member}'.",
		"missing_signal_method": "Node '{node}' ({type}) has no method '{member}'.",
		"broken_autoload": "Autoload {name} references a missing file: {path}",
		"broken_script_resource": "The script loads a missing resource: {path}",
		"missing_input_action": "Input action '{action}' is not defined in the Input Map. Check whether it is registered at runtime.",
		"broken_main_scene": "The configured main scene does not exist: {path}",
		"broken_resource_path": "The referenced resource does not exist: {path}",
		"editor_initial_summary": "Run an audit to check project resources.",
		"editor_location": "Location",
		"editor_message": "Message",
		"editor_missing_script": "Script not found: {path}. Run the audit again.",
		"editor_open_script": "Double-click or press Enter to open in the Script editor.",
		"editor_run_audit": "Run Audit",
		"editor_rule": "Rule",
		"editor_severity": "Severity",
		"editor_summary": "Scanned {files} files. {errors}, {warnings}.",
		"editor_error_count": "{count} error(s)",
		"editor_warning_count": "{count} warning(s)",
		"editor_finished": "Finished {time}  (Duration: {duration} s)",
		"invalid_project_config": "Godot could not parse project.godot.",
		"invalid_project_root": "No project.godot file was found in the selected project root.",
		"missing_main_scene": "No main scene is configured.",
		"missing_scene_node": "Script {script}:{line} requires node '{node}', but it is missing from this scene.",
		"scene_node_type": "Script {script}:{line} expects node '{node}' to be {expected}, but it is {actual}.",
		"required_property_missing": "Required property {class_name}.{property} has no value.",
		"recommended_property_missing": "Recommended property {class_name}.{property} has no value.",
		"invalid_audit_config": "Could not read the audit configuration or its resource property sections.",
		"missing_super_callback": "{method} overrides the callback in {base} without calling super. Call super.{method}({args}) to keep the inherited behavior or remove the override if unused.",
		"report_counts": "Errors: {errors}  Warnings: {warnings}",
		"report_scanned_files": "Scanned files: {files}",
		"report_title": "Release Audit",
		"severity_error": "ERROR",
		"severity_info": "INFO",
		"severity_warning": "WARNING",
		"unreadable_resource": "Godot could not read this resource file.",
	},
	"fr": {
		"invalid_scene_type_rule": "Règle de type de scène « {rule} » invalide : indiquez Classe.propriété et un nom de classe connu.",
		"stale_resource_property": "La propriété sérialisée {class_name}.{property} n'est pas déclarée par le script de ressource. Vérifiez si elle a été renommée ou supprimée.",
		"scene_root_type": "{class_name}.{property} référence {scene}, dont la racine n'est pas de type {expected}.",
		"missing_signal_node": "La connexion de signal référence le nœud introuvable « {node} ».",
		"missing_signal": "Le nœud « {node} » ({type}) n'a pas de signal « {member} ».",
		"missing_signal_method": "Le nœud « {node} » ({type}) n'a pas de méthode « {member} ».",
		"broken_autoload": "L'autoload {name} référence un fichier introuvable : {path}",
		"broken_script_resource": "Le script charge une ressource introuvable : {path}",
		"missing_input_action": "L'action « {action} » est absente de l'Input Map. Vérifiez si elle est enregistrée à l'exécution.",
		"broken_main_scene": "La scène principale configurée n'existe pas : {path}",
		"broken_resource_path": "La ressource référencée n'existe pas : {path}",
		"editor_initial_summary": "Lancez un audit pour vérifier les ressources du projet.",
		"editor_location": "Emplacement",
		"editor_message": "Message",
		"editor_missing_script": "Script introuvable : {path}. Relancez l'audit.",
		"editor_open_script": "Double-cliquez ou appuyez sur Entrée pour ouvrir dans l'éditeur de scripts.",
		"editor_run_audit": "Lancer l'audit",
		"editor_rule": "Règle",
		"editor_severity": "Gravité",
		"editor_summary": "{files} fichiers analysés. {errors}, {warnings}.",
		"editor_error_count": "{count} erreur(s)",
		"editor_warning_count": "{count} avertissement(s)",
		"editor_finished": "Terminé le {time}  (Durée : {duration} s)",
		"invalid_project_config": "Godot n'a pas pu analyser project.godot.",
		"invalid_project_root": "Aucun fichier project.godot n'a été trouvé dans la racine du projet sélectionnée.",
		"missing_main_scene": "Aucune scène principale n'est configurée.",
		"missing_scene_node": "Le script {script}:{line} exige le nœud « {node} », absent de cette scène.",
		"scene_node_type": "Le script {script}:{line} attend un nœud « {node} » de type {expected}, mais son type est {actual}.",
		"required_property_missing": "La propriété obligatoire {class_name}.{property} n'a pas de valeur.",
		"recommended_property_missing": "La propriété recommandée {class_name}.{property} n'a pas de valeur.",
		"invalid_audit_config": "Impossible de lire la configuration de l'audit ou ses sections de propriétés de ressources.",
		"missing_super_callback": "{method} redéfinit la méthode de {base} sans appeler super. Appelez super.{method}({args}) pour conserver le comportement hérité ou supprimez la redéfinition si elle est inutile.",
		"report_counts": "Erreurs : {errors}  Avertissements : {warnings}",
		"report_scanned_files": "Fichiers analysés : {files}",
		"report_title": "Audit de version",
		"severity_error": "ERREUR",
		"severity_info": "INFO",
		"severity_warning": "AVERTISSEMENT",
		"unreadable_resource": "Godot n'a pas pu lire ce fichier de ressource.",
	},
}

static var preferred_locale := ""


static func set_locale(locale: String) -> void:
	preferred_locale = locale


static func text(key: String, values: Dictionary = {}) -> String:
	var language := _language()
	var messages: Dictionary = MESSAGES.get(language, MESSAGES["en"])
	var template := str(messages.get(key, MESSAGES["en"].get(key, key)))
	return template.format(values)


static func _language() -> String:
	var locale := preferred_locale
	if locale.is_empty():
		locale = TranslationServer.get_locale()
	return locale.replace("-", "_").get_slice("_", 0).to_lower()
