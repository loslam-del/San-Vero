extends Area3D
class_name SanVeroPickup

@export_enum("food", "water") var item_type: String = "food"
@export var restore_amount: float = 30.0
@export var item_label: String = "Предмет"

func collect(player: SanVeroPlayer) -> void:
    if item_type == "food":
        player.consume_food(restore_amount)
    else:
        player.drink_water(restore_amount)
