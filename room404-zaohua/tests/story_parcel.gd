extends RefCounted
## Arrange an ordinary, earned second-night delivery through the same
## drawer and conversation as the interactive route. No stock injection.
static func earn(g)->bool:
	if g.s.night!=2 or g.s.stock.packet or g.s.items.noodles or g.s.items.hot:return false
	g.interact("cabinet")
	g.choose("take_driver")
	if g.s.hand!="driver":return false
	if not g.s.event:g.advance(22.)
	if g.s.event!="chen":return false
	g.interact("door")
	for answer:String in ["pick0","pick1","pick0"]:
		if g.option(answer)<0:return false
		g.choose(answer)
		g.choose("next")
	return g.exploring() and g.s.event_index==1 and g.s.stock.packet and g.has("loan") and not g.s.items.driver
