extends Area3D
class_name SanVeroSecretArea

@export var secret_name: String = "Неизвестный секрет"
@export_multiline var discovery_text: String = "Ты нашёл скрытое место."

var _found := false

func _ready() -> void:
    body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node3D) -> void:
    if _found or not body.is_in_group("player"):
        return
    _found = true
    if body.has_method("discover_secret"):
        body.discover_secret(secret_name)
    print("СЕКРЕТ: ", secret_name, " — ", discovery_text)
