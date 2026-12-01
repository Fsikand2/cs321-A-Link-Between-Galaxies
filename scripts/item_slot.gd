extends TextureButton

var item: Item

func setup(new_item: Item):
	item = new_item
	texture_normal = item.icon
