class_name WebSocketFraming
extends RefCounted

## Minimal RFC6455 text framing for server-side peers after a manual 101.
## Client frames are masked; server frames are not.
const MAGIC := "258EAFA5-E914-47DA-95CA-C5AB0DC85B11"
const OP_TEXT := 0x1
const OP_CLOSE := 0x8
const OP_PING := 0x9
const OP_PONG := 0xA


static func accept_key(sec_key: String) -> String:
	var digest := (sec_key.strip_edges() + MAGIC).sha1_buffer()
	return Marshalls.raw_to_base64(digest)


static func upgrade_response(sec_key: String, protocol: String = "") -> PackedByteArray:
	var lines := "HTTP/1.1 101 Switching Protocols\r\n"
	lines += "Upgrade: websocket\r\n"
	lines += "Connection: Upgrade\r\n"
	lines += "Sec-WebSocket-Accept: %s\r\n" % accept_key(sec_key)
	if not protocol.is_empty():
		lines += "Sec-WebSocket-Protocol: %s\r\n" % protocol
	lines += "\r\n"
	return lines.to_utf8_buffer()


static func encode_text(text: String) -> PackedByteArray:
	return encode_frame(OP_TEXT, text.to_utf8_buffer(), false)


static func encode_binary(payload: PackedByteArray) -> PackedByteArray:
	return encode_frame(0x2, payload, false)


static func encode_pong(payload: PackedByteArray = PackedByteArray()) -> PackedByteArray:
	return encode_frame(OP_PONG, payload, false)


static func encode_close(code: int = 1000, reason: String = "") -> PackedByteArray:
	var payload := PackedByteArray()
	payload.append((code >> 8) & 0xFF)
	payload.append(code & 0xFF)
	payload.append_array(reason.to_utf8_buffer())
	return encode_frame(OP_CLOSE, payload, false)


static func try_decode(buffer: PackedByteArray) -> Dictionary:
	if buffer.size() < 2:
		return {}
	var b0 := buffer[0]
	var b1 := buffer[1]
	var opcode := b0 & 0x0F
	var masked := (b1 & 0x80) != 0
	var length := b1 & 0x7F
	var offset := 2
	if length == 126:
		if buffer.size() < 4:
			return {}
		length = (buffer[2] << 8) | buffer[3]
		offset = 4
	elif length == 127:
		if buffer.size() < 10:
			return {}
		length = 0
		for index in range(8):
			length = (length << 8) | buffer[2 + index]
		offset = 10
	var mask := PackedByteArray()
	if masked:
		if buffer.size() < offset + 4:
			return {}
		mask = buffer.slice(offset, offset + 4)
		offset += 4
	if buffer.size() < offset + length:
		return {}
	var payload := buffer.slice(offset, offset + length)
	if masked:
		for index in payload.size():
			payload[index] = payload[index] ^ mask[index % 4]
	return {
		"opcode": opcode,
		"payload": payload,
		"consumed": offset + length,
	}


static func encode_frame(opcode: int, payload: PackedByteArray, mask: bool) -> PackedByteArray:
	var out := PackedByteArray()
	out.append(0x80 | (opcode & 0x0F))
	var length := payload.size()
	if length < 126:
		out.append((0x80 if mask else 0) | length)
	elif length <= 0xFFFF:
		out.append((0x80 if mask else 0) | 126)
		out.append((length >> 8) & 0xFF)
		out.append(length & 0xFF)
	else:
		out.append((0x80 if mask else 0) | 127)
		for shift in [56, 48, 40, 32, 24, 16, 8, 0]:
			out.append((length >> shift) & 0xFF)
	if mask:
		var key := PackedByteArray([1, 2, 3, 4])
		out.append_array(key)
		var masked := PackedByteArray()
		masked.resize(payload.size())
		for index in payload.size():
			masked[index] = payload[index] ^ key[index % 4]
		out.append_array(masked)
	else:
		out.append_array(payload)
	return out
