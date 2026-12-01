#+private
package nbt

import "core:bytes"
import "core:encoding/endian"
import "core:fmt"
import "core:strings"

_read_byte :: proc(reader: ^bytes.Reader) -> TagByte {
	val, err := bytes.reader_read_byte(reader)
	if err != nil {
		fmt.eprintln("TagByte reader error", err)
		return 0
	}

	return val
}

_read_n_bytes_fixed :: #force_inline proc(reader: ^bytes.Reader, $N: int) -> [N]byte {
	buff: [N]byte
	read_count, err := bytes.reader_read(reader, buff[:])
	if err != nil {
		fmt.eprintln("Reader error", err)
		return {}
	}
	if read_count < N {
		fmt.eprintln("Not enough characters are read")
		return {}
	}

	return buff
}

// FREE!
_read_n_bytes :: #force_inline proc(reader: ^bytes.Reader, size: int) -> []byte {
	buff := make([]byte, size)
	read_count, err := bytes.reader_read(reader, buff[:])
	if err != nil {
		fmt.eprintln("TagShort reader error", err)
		return {}
	}
	if read_count < size {
		fmt.eprintln("Not enough characters are read for TagShort")
		return {}
	}

	return buff
}

_read_short :: proc(reader: ^bytes.Reader) -> TagShort {
	buff := _read_n_bytes_fixed(reader, 2)

	val, ok := endian.get_i16(buff[:], .Big)
	if !ok {
		fmt.eprintln("Couldn't convert read value of TagShort")
	}

	return val
}

_read_int :: proc(reader: ^bytes.Reader) -> TagInt {
	buff := _read_n_bytes_fixed(reader, 4)

	val, ok := endian.get_i32(buff[:], .Big)
	if !ok {
		fmt.eprintln("Couldn't convert read value of TagInt")
	}

	return val
}

_read_long :: proc(reader: ^bytes.Reader) -> TagLong {
	buff := _read_n_bytes_fixed(reader, 8)

	val, ok := endian.get_i64(buff[:], .Big)
	if !ok {
		fmt.eprintln("Couldn't convert read value of TagLong")
	}

	return val
}

_read_float :: proc(reader: ^bytes.Reader) -> TagFloat {
	buff := _read_n_bytes_fixed(reader, 4)

	val, ok := endian.get_f32(buff[:], .Big)
	if !ok {
		fmt.eprintln("Couldn't convert read value of TagFloat")
	}

	return val
}

_read_double :: proc(reader: ^bytes.Reader) -> TagDouble {
	buff := _read_n_bytes_fixed(reader, 8)

	val, ok := endian.get_f64(buff[:], .Big)
	if !ok {
		fmt.eprintln("Couldn't convert read value of TagDouble")
	}

	return val
}

_read_byte_array :: proc(reader: ^bytes.Reader) -> TagByteArray {
	array_length := _read_int(reader)

	buff := make([]byte, array_length)
	read_count, err := bytes.reader_read(reader, buff[:])
	if err != nil {
		fmt.eprintln("TagByteArray reader error", err)
		return {}
	}
	if read_count < int(array_length) {
		fmt.eprintln("Not enough characters are read for TagByteArray")
		return {}
	}

	return buff
}

_read_int_array :: proc(reader: ^bytes.Reader) -> TagIntArray {
	array_length := _read_int(reader)

	buff := _read_n_bytes(reader, int(array_length * 4))
	defer delete(buff)

	arr := make([]i32, array_length)
	for i in 0 ..< array_length {
		val, ok := endian.get_i32(buff[i * 4:], .Big)
		if !ok {
			fmt.eprintln("Couldn't convert a read value in TagIntArray")
		}

		arr[i] = val
	}
	return arr
}

_read_long_array :: proc(reader: ^bytes.Reader) -> TagLongArray {
	array_length := _read_int(reader)

	buff := _read_n_bytes(reader, int(array_length * 8))
	defer delete(buff)

	arr := make([]i64, array_length)
	for i in 0 ..< array_length {
		val, ok := endian.get_i64(buff[i * 8:], .Big)
		if !ok {
			fmt.eprintln("Couldn't convert a read value in TagLongArray")
		}

		arr[i] = val
	}
	return arr
}

_read_string :: proc(reader: ^bytes.Reader) -> TagString {
	length_buff := _read_n_bytes_fixed(reader, 2)

	string_byte_length, ok := endian.get_u16(length_buff[:], .Big)
	if !ok {
		fmt.eprintln("Couldn't convert length value of TagString")
	}

	buff := _read_n_bytes(reader, int(string_byte_length))
	defer delete(buff)

	str, err := strings.clone_from_bytes(buff)
	if err != nil {
		fmt.eprintln("Couldn't clone string from buffer", err)
	}

	return str
}

_read_list :: proc(reader: ^bytes.Reader) -> TagList {
	tag_type := TagType(_read_byte(reader))
	list_length := _read_int(reader)

	switch tag_type {
	case .End:
		if list_length != 0 {
			fmt.eprintln("Got TagEnd as element type of TagList while the length is", list_length)
		}
		return {}

	case .Byte:
		array := make([]TagByte, list_length)
		for i in 0 ..< list_length {
			array[i] = _read_byte(reader)
		}
		return array

	case .Short:
		array := make([]TagShort, list_length)
		for i in 0 ..< list_length {
			array[i] = _read_short(reader)
		}
		return array

	case .Int:
		array := make([]TagInt, list_length)
		for i in 0 ..< list_length {
			array[i] = _read_int(reader)
		}
		return array

	case .Long:
		array := make([]TagLong, list_length)
		for i in 0 ..< list_length {
			array[i] = _read_long(reader)
		}
		return array

	case .Float:
		array := make([]TagFloat, list_length)
		for i in 0 ..< list_length {
			array[i] = _read_float(reader)
		}
		return array

	case .Double:
		array := make([]TagDouble, list_length)
		for i in 0 ..< list_length {
			array[i] = _read_double(reader)
		}
		return array

	case .ByteArray:
		array := make([]TagByteArray, list_length)
		for i in 0 ..< list_length {
			array[i] = _read_byte_array(reader)
		}
		return array

	case .String:
		array := make([]TagString, list_length)
		for i in 0 ..< list_length {
			array[i] = _read_string(reader)
		}
		return array

	case .List:
		array := make([]TagList, list_length)
		for i in 0 ..< list_length {
			array[i] = _read_list(reader)
		}
		return array

	case .Compound:
		array := make([]TagCompound, list_length)
		for i in 0 ..< list_length {
			array[i] = _read_compound(reader)
		}
		return array

	case .IntArray:
		array := make([]TagIntArray, list_length)
		for i in 0 ..< list_length {
			array[i] = _read_int_array(reader)
		}
		return array

	case .LongArray:
		array := make([]TagLongArray, list_length)
		for i in 0 ..< list_length {
			array[i] = _read_long_array(reader)
		}
		return array
	}

	// Should be unreachable
	unreachable()
}

_read_compound :: proc(reader: ^bytes.Reader) -> TagCompound {
	compound := make(TagCompound)

	tag_type := TagType(_read_byte(reader))
	for tag_type != .End {
		tag_name := _read_string(reader)

		switch tag_type {
		case .End:
			// Should be unreachable
			unreachable()

		case .Byte:
			compound[tag_name] = _read_byte(reader)

		case .Short:
			compound[tag_name] = _read_short(reader)

		case .Int:
			compound[tag_name] = _read_int(reader)

		case .Long:
			compound[tag_name] = _read_long(reader)

		case .Float:
			compound[tag_name] = _read_float(reader)

		case .Double:
			compound[tag_name] = _read_double(reader)

		case .ByteArray:
			compound[tag_name] = _read_byte_array(reader)

		case .String:
			compound[tag_name] = _read_string(reader)

		case .List:
			compound[tag_name] = _read_list(reader)

		case .Compound:
			compound[tag_name] = _read_compound(reader)

		case .IntArray:
			compound[tag_name] = _read_int_array(reader)

		case .LongArray:
			compound[tag_name] = _read_long_array(reader)
		}

		tag_type = TagType(_read_byte(reader))
	}

	return compound
}


_encode_primitive_only :: proc(
	buffer: ^bytes.Buffer,
	primitive: $E,
	put_proc: proc "contextless" (_: []byte, _: endian.Byte_Order, _: E) -> bool,
) {
	raw: [size_of(E)]u8
	put_proc(raw[:], .Big, primitive)
	bytes.buffer_write(buffer, raw[:])
}

_encode_short :: proc(buffer: ^bytes.Buffer, value: i16) {
	_encode_primitive_only(buffer, value, endian.put_i16)
}

_encode_int :: proc(buffer: ^bytes.Buffer, value: i32) {
	_encode_primitive_only(buffer, value, endian.put_i32)
}

_encode_long :: proc(buffer: ^bytes.Buffer, value: i64) {
	_encode_primitive_only(buffer, value, endian.put_i64)
}

_encode_float :: proc(buffer: ^bytes.Buffer, value: f32) {
	_encode_primitive_only(buffer, value, endian.put_f32)
}

_encode_double :: proc(buffer: ^bytes.Buffer, value: f64) {
	_encode_primitive_only(buffer, value, endian.put_f64)
}

_encode_byte_array :: proc(buffer: ^bytes.Buffer, value: []u8) {
	_encode_int(buffer, i32(len(value))) // encode length first
	for v in value {
		bytes.buffer_write_byte(buffer, v)
	}
}

_encode_string :: proc(buffer: ^bytes.Buffer, value: string) {
	_encode_short(buffer, i16(len(value))) // encode length first
	for i in 0 ..< len(value) {
		b := value[i]
		bytes.buffer_write_byte(buffer, b)
	}
}

_encode_list :: proc(buffer: ^bytes.Buffer, tag_list: TagList) {
	switch list in tag_list {
	case []TagByte:
		bytes.buffer_write_byte(buffer, u8(TagType.Byte))
		_encode_int(buffer, i32(len(list)))

		for v in list {
			bytes.buffer_write_byte(buffer, v)
		}

	case []TagShort:
		bytes.buffer_write_byte(buffer, u8(TagType.Short))
		_encode_int(buffer, i32(len(list)))

		for v in list {
			_encode_short(buffer, v)
		}

	case []TagInt:
		bytes.buffer_write_byte(buffer, u8(TagType.Int))
		_encode_int(buffer, i32(len(list)))

		for v in list {
			_encode_int(buffer, v)
		}

	case []TagLong:
		bytes.buffer_write_byte(buffer, u8(TagType.Long))
		_encode_int(buffer, i32(len(list)))

		for v in list {
			_encode_long(buffer, v)
		}

	case []TagFloat:
		bytes.buffer_write_byte(buffer, u8(TagType.Float))
		_encode_int(buffer, i32(len(list)))

		for v in list {
			_encode_float(buffer, v)
		}

	case []TagDouble:
		bytes.buffer_write_byte(buffer, u8(TagType.Double))
		_encode_int(buffer, i32(len(list)))

		for v in list {
			_encode_double(buffer, v)
		}

	case []TagByteArray:
		bytes.buffer_write_byte(buffer, u8(TagType.ByteArray))
		_encode_int(buffer, i32(len(list)))

		for v in list {
			_encode_byte_array(buffer, v)
		}

	case []TagString:
		bytes.buffer_write_byte(buffer, u8(TagType.String))
		_encode_int(buffer, i32(len(list)))

		for v in list {
			_encode_string(buffer, v)
		}

	case []TagList:
		bytes.buffer_write_byte(buffer, u8(TagType.List))
		_encode_int(buffer, i32(len(list)))

		for v in list {
			_encode_list(buffer, v)
		}

	case []TagCompound:
		bytes.buffer_write_byte(buffer, u8(TagType.Compound))
		_encode_int(buffer, i32(len(list)))

		for v in list {
			_encode_compound(buffer, v)
		}

	case []TagIntArray:
		bytes.buffer_write_byte(buffer, u8(TagType.IntArray))
		_encode_int(buffer, i32(len(list)))

		for v in list {
			_encode_int_array(buffer, v)
		}

	case []TagLongArray:
		bytes.buffer_write_byte(buffer, u8(TagType.LongArray))
		_encode_int(buffer, i32(len(list)))

		for v in list {
			_encode_long_array(buffer, v)
		}

	}
}

_encode_compound :: proc(buffer: ^bytes.Buffer, compound: TagCompound) {
	for key in compound {
		compound_tag := compound[key]

		switch tag_value in compound_tag {
		case TagEnd:
		//bytes.buffer_write_byte(buffer, u8(TagType.End))
			fmt.eprintln("End Tags are not allowed in compounds! Skipped...")

		case TagByte:
			bytes.buffer_write_byte(buffer, u8(TagType.Byte))
			_encode_string(buffer, key)
			bytes.buffer_write_byte(buffer, tag_value)

		case TagShort:
			bytes.buffer_write_byte(buffer, u8(TagType.Short))
			_encode_string(buffer, key)
			_encode_short(buffer, tag_value)

		case TagInt:
			bytes.buffer_write_byte(buffer, u8(TagType.Int))
			_encode_string(buffer, key)
			_encode_int(buffer, tag_value)

		case TagLong:
			bytes.buffer_write_byte(buffer, u8(TagType.Long))
			_encode_string(buffer, key)
			_encode_long(buffer, tag_value)

		case TagFloat:
			bytes.buffer_write_byte(buffer, u8(TagType.Float))
			_encode_string(buffer, key)
			_encode_float(buffer, tag_value)

		case TagDouble:
			bytes.buffer_write_byte(buffer, u8(TagType.Double))
			_encode_string(buffer, key)
			_encode_double(buffer, tag_value)

		case TagByteArray:
			bytes.buffer_write_byte(buffer, u8(TagType.ByteArray))
			_encode_string(buffer, key)
			_encode_byte_array(buffer, tag_value)

		case TagString:
			bytes.buffer_write_byte(buffer, u8(TagType.String))
			_encode_string(buffer, key)
			_encode_string(buffer, tag_value)

		case TagList:
			bytes.buffer_write_byte(buffer, u8(TagType.List))
			_encode_string(buffer, key)
			_encode_list(buffer, tag_value)

		case TagCompound:
			bytes.buffer_write_byte(buffer, u8(TagType.Compound))
			_encode_string(buffer, key)
			_encode_compound(buffer, tag_value)

		case TagIntArray:
			bytes.buffer_write_byte(buffer, u8(TagType.IntArray))
			_encode_string(buffer, key)
			_encode_int_array(buffer, tag_value)

		case TagLongArray:
			bytes.buffer_write_byte(buffer, u8(TagType.LongArray))
			_encode_string(buffer, key)
			_encode_long_array(buffer, tag_value)
		}
	}

	bytes.buffer_write_byte(buffer, u8(TagType.End))	// encode a single end tag after compound
}

_encode_int_array :: proc(buffer: ^bytes.Buffer, value: []i32) {
	_encode_int(buffer, i32(len(value))) // encode length first
	for v in value {
		_encode_int(buffer, v)
	}
}

_encode_long_array :: proc(buffer: ^bytes.Buffer, value: []i64) {
	_encode_int(buffer, i32(len(value))) // encode length first
	for v in value {
		_encode_long(buffer, v)
	}
}
