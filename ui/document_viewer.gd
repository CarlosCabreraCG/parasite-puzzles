class_name DocumentViewer
extends ModalPanel

@onready var _title: Label = %DocumentTitle
@onready var _body: Label = %DocumentBody
@onready var _scroll: ScrollContainer = %DocumentScroll


func _ready() -> void:
	super._ready()
	(%DocumentClose as Button).pressed.connect(close)


func open(title: String, body: String) -> void:
	_title.text = title
	_body.text = body
	_scroll.scroll_vertical = 0
	_show_modal()


func _is_close_event(event: InputEvent) -> bool:
	return super._is_close_event(event) or event.is_action_pressed(&"interact")
