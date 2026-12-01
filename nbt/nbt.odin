package nbt

import "core:bytes"
import "core:fmt"
import "core:mem"

TagType :: enum byte {
	End,
	Byte,
	Short,
	Int,
	Long,
	Float,
	Double,
	ByteArray,
	String,
	List,
	Compound,
	IntArray,
	LongArray,
}

TagEnd :: distinct u8
TagByte :: byte
TagShort :: i16
TagInt :: i32
TagLong :: i64
TagFloat :: f32
TagDouble :: f64
TagByteArray :: []u8
TagString :: string
TagList :: union {
	[]TagByte,
	[]TagShort,
	[]TagInt,
	[]TagLong,
	[]TagFloat,
	[]TagDouble,
	[]TagByteArray,
	[]TagString,
	[]TagList,
	[]TagCompound,
	[]TagIntArray,
	[]TagLongArray,
}
TagCompound :: map[string]SingleTag
TagIntArray :: []TagInt
TagLongArray :: []TagLong

SingleTag :: union {
	TagEnd,
	TagByte,
	TagShort,
	TagInt,
	TagLong,
	TagFloat,
	TagDouble,
	TagByteArray,
	TagString,
	TagList,
	TagCompound,
	TagIntArray,
	TagLongArray,
}

Nbt :: struct {
	name: string,
	root: TagCompound,
}

// Parses Nbt as a tree structure, makes allocations using the given allocator
// It is suggested to use a new allocator to be able to batch free all Nbt data after use
parse_nbt :: proc(raw_nbt: []byte, allocator := context.allocator) -> Nbt {
	context.allocator = allocator

	reader: bytes.Reader
	bytes.reader_init(&reader, raw_nbt)

	root_tag_type, err := bytes.reader_read_byte(&reader)
	if err != nil {
		fmt.eprintln("Byte reader error", err)
		return {}
	}
	if TagType(root_tag_type) != .Compound {
		if root_tag_type == 31 {
			fmt.eprintln(
				"Unexpected Root Tag. Ensure decompressing the data with GZIP before parsing!",
			)
			return {}
		}

		fmt.eprintln("Root tag is not COMPOUND! but", TagType(root_tag_type))
		return {}
	}

	root_name := _read_string(&reader)
	root_compound := _read_compound(&reader)

	return Nbt{name = root_name, root = root_compound}
}

// Encodes the Nbt tree structure into decoded bytes
// Don't forget to free the byte array after use
// (Encoded compounds may have their fields ordered differently)
encode_nbt :: proc(nbt: Nbt, allocator := context.allocator) -> []byte {
	context.allocator = allocator

	buffer: bytes.Buffer
	bytes.buffer_init_allocator(&buffer, 0, mem.Kilobyte)

	bytes.buffer_write_byte(&buffer, u8(TagType.Compound))	// start of the nbt is denoted with compound tag
	_encode_string(&buffer, nbt.name)
	_encode_compound(&buffer, nbt.root)

	return bytes.buffer_to_bytes(&buffer)
}

// Encodes a single Nbt tag (and its children recursively) to a buffer
encode_single_tag :: proc(buffer: ^bytes.Buffer, tag: SingleTag, allocator := context.allocator) {
	context.allocator = allocator

	switch tag_value in tag {
	case TagEnd:
		bytes.buffer_write_byte(buffer, u8(TagType.End))

	case TagByte:
		bytes.buffer_write_byte(buffer, u8(TagType.Byte))
		bytes.buffer_write_byte(buffer, tag_value)

	case TagShort:
		bytes.buffer_write_byte(buffer, u8(TagType.Short))
		_encode_short(buffer, tag_value)

	case TagInt:
		bytes.buffer_write_byte(buffer, u8(TagType.Int))
		_encode_int(buffer, tag_value)

	case TagLong:
		bytes.buffer_write_byte(buffer, u8(TagType.Long))
		_encode_long(buffer, tag_value)

	case TagFloat:
		bytes.buffer_write_byte(buffer, u8(TagType.Float))
		_encode_float(buffer, tag_value)

	case TagDouble:
		bytes.buffer_write_byte(buffer, u8(TagType.Double))
		_encode_double(buffer, tag_value)

	case TagByteArray:
		bytes.buffer_write_byte(buffer, u8(TagType.ByteArray))
		_encode_byte_array(buffer, tag_value)

	case TagString:
		bytes.buffer_write_byte(buffer, u8(TagType.String))
		_encode_string(buffer, tag_value)

	case TagList:
		bytes.buffer_write_byte(buffer, u8(TagType.List))
		_encode_list(buffer, tag_value)

	case TagCompound:
		bytes.buffer_write_byte(buffer, u8(TagType.Compound))
		_encode_compound(buffer, tag_value)

	case TagIntArray:
		bytes.buffer_write_byte(buffer, u8(TagType.IntArray))
		_encode_int_array(buffer, tag_value)

	case TagLongArray:
		bytes.buffer_write_byte(buffer, u8(TagType.LongArray))
		_encode_long_array(buffer, tag_value)
	}
}
