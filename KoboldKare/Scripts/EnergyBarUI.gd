extends Control

@export var target_kobold: Node
@export var energy_bar_texture: Texture2D
@export var energy_color: Color = Color.WHITE
@export var dead_color: Color = Color.GRAY
@export var flash_curve: Curve
@export var bar_size: int = 18

var energy_bars: Array[TextureRect] = []
var tweens: Dictionary = {} # index -> Tween

func _ready():
    if target_kobold and target_kobold.has_signal("energy_changed"):
        target_kobold.energy_changed.connect(_on_energy_changed)
        _on_energy_changed(target_kobold.get_energy(), target_kobold.get_max_energy())
    else:
        push_warning("EnergyBarUI: target_kobold is not set or missing energy_changed signal.")

func _on_energy_changed(energy: float, max_energy: float):
    # Stop all active tweens
    for tween in tweens.values():
        if tween and tween.is_valid():
            tween.kill()
    tweens.clear()
    
    # Ensure we have enough bars
    for i in range(energy_bars.size(), int(max_energy)):
        var bar = TextureRect.new()
        bar.texture = energy_bar_texture
        bar.color = dead_color
        bar.custom_minimum_size = Vector2(bar_size, bar_size)
        bar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        bar.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        add_child(bar)
        energy_bars.append(bar)
    
    # Delete extra bars if max_energy decreased
    while energy_bars.size() > int(max_energy):
        var bar = energy_bars.pop_back()
        bar.queue_free()
    
    # Set colors with flash animation
    for i in range(energy_bars.size()):
        var bar = energy_bars[i]
        var new_color = energy_color if i < energy else dead_color
        if bar.color != new_color:
            _flash_change(bar, new_color, i)

func _flash_change(bar: TextureRect, new_color: Color, index: int):
    var old_color = bar.color
    var duration = 1.0
    var tween = create_tween()
    tween.tween_method(
        func(value: float): _animate_color(value, bar, old_color, new_color),
        0.0, 1.0, duration
    )
    tween.tween_callback(func(): bar.color = new_color)
    tweens[index] = tween

func _animate_color(t: float, bar: TextureRect, old_color: Color, new_color: Color):
    var sample = flash_curve.sample(t) if flash_curve else t
    bar.color = old_color.lerp(new_color, sample)
