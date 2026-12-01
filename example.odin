package example

import "core:bytes"
import "core:os"
import "core:compress/gzip"
import "core:fmt"
import vmem "core:mem/virtual"
import "nbt"

reading_example :: proc() {
	// Read the Nbt data and don't forget to uncompress it
	file_path := ".\\level.dat"

	buffer: bytes.Buffer
	err := gzip.load_from_file(file_path, &buffer)
	if err != nil {
		fmt.eprintfln("Error while decompressing NBT at %v: %v", file_path, err)
	}

	// Use a new Arena to be able to batch free all Nbt data at once
	arena: vmem.Arena
	_ = vmem.arena_init_growing(&arena)
	arena_allocator := vmem.arena_allocator(&arena)
	defer vmem.arena_destroy(&arena)

	// Parse and read Nbt
	parsed_nbt := nbt.parse_nbt(bytes.buffer_to_bytes(&buffer), allocator = arena_allocator)

	world_data := parsed_nbt.root["Data"].(nbt.TagCompound)

	world_name := world_data["LevelName"]

	difficulty_settings := world_data["difficulty_settings"].(nbt.TagCompound)
	world_difficulty := difficulty_settings["difficulty"]

	version_info := world_data["Version"].(nbt.TagCompound)
	world_version := version_info["Name"]

	fmt.printfln("World Name: %v", world_name)
	fmt.printfln("World Difficulty: %v", world_difficulty)
	fmt.printfln("World Version: %v", world_version)
}

writing_example :: proc() {
	// Use a new Arena to be able to batch free all Nbt data at once
	arena: vmem.Arena
	_ = vmem.arena_init_growing(&arena)
	arena_allocator := vmem.arena_allocator(&arena)
	defer vmem.arena_destroy(&arena)

	// Define Nbt fields
	my_nbt: nbt.Nbt
	my_nbt.name = "My Nbt File"

	my_nbt.root = make(nbt.TagCompound, arena_allocator)

	data_tag := make(nbt.TagCompound, arena_allocator)
	data_tag["version"] = "1.12.2"
	data_tag["user"] = "sessizleylek"
	data_tag["user_stats"] = nbt.TagIntArray {31, 69, 420}
	my_nbt.root["Data"] = data_tag

	game_list_tag := []string {"minecraft", "portal2", "outer_wilds", "hollow_knight"}
	my_nbt.root["Games"] = nbt.TagList(game_list_tag)

	// Encode to bytes and save
	raw_bytes := nbt.encode_nbt(my_nbt, arena_allocator)
	if err := os.write_entire_file_from_bytes("MyNbt.dat", raw_bytes); err != nil {
		fmt.eprintln("An error occured while saving the Encoded nbt file", err)
	}

	// You can now check if your file is successfully encoded with
	// a tool like NbtExplorer or you can use this library again
	// You may also need to compress this with gzip using core:compress/deflate for level.dat files
}

main :: proc() {

	reading_example()
	writing_example()

}
