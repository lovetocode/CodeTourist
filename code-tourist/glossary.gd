
class_name Glossary
extends RefCounted

const DATA := {
	# AArch64
	"mov": "Copy a value or register into a register. mov x0, #5 puts 5 in x0.",
	"movz": "Put a 16-bit constant in a register and zero all the other bits.",
	"movk": "Put a 16-bit constant into part of a register and keep the other bits. Used to build big numbers 16 bits at a time.",
	"ldr": "Load a value from memory into a register.",
	"str": "Store a register's value into memory.",
	"ldp": "Load two registers from memory in one instruction (a pair).",
	"stp": "Store two registers to memory in one instruction. Often saves x29 and x30 at the start of a function.",
	"add": "Add two values. add x0, x1, x2 means x0 = x1 + x2.",
	"sub": "Subtract. sub x0, x1, x2 means x0 = x1 - x2.",
	"mul": "Multiply two registers.",
	"madd": "Multiply then add: d = a * b + c.",
	"cmp": "Compare two values by subtracting them. It sets the flags and throws the result away. A branch like b.eq uses the flags next.",
	"b": "Branch: jump to a label. Like goto.",
	"bl": "Branch with link: call a function. The return address is saved in x30.",
	"br": "Branch to the address held in a register.",
	"blr": "Call a function whose address is in a register.",
	"ret": "Return from a function by jumping to the address in x30.",
	"cbz": "Branch if the register is zero.",
	"cbnz": "Branch if the register is not zero.",
	"svc": "Supervisor call: ask the OS kernel to do something (a syscall). On Linux the syscall number goes in x8.",
	"adrp": "Get the address of the 4KB page holding a symbol. Usually paired with add or ldr to reach the exact address.",
	"adr": "Get the address of a nearby label.",
	"and": "Bitwise AND.",
	"orr": "Bitwise OR.",
	"eor": "Bitwise XOR (exclusive or).",
	"lsl": "Logical shift left. Multiplies by powers of two.",
	"lsr": "Logical shift right. Divides unsigned values by powers of two.",
	"asr": "Arithmetic shift right. Keeps the sign bit, so it works for negative numbers.",
	# C
	"include": "Pastes another file's contents in before compiling.",
	"define": "Creates a macro: a name that gets replaced with other text before compiling.",
	"typedef": "Gives an existing type a new name.",
	"struct": "A group of named fields stored together.",
	"sizeof": "Gives the size in bytes of a type or variable.",
	"static": "In a function: keeps its value between calls. At file level: only visible inside this file.",
	"const": "The value can't be changed after it is set.",
	"void": "No value. A void function returns nothing.",
	"malloc": "Ask for a block of memory at runtime. Must be released with free.",
	"free": "Give memory from malloc back.",
	"printf": "Print formatted text. %d means an integer, %s a string.",
	"return": "Leave the function, optionally handing back a value.",
	"if": "Run the next block only when the condition is true.",
	"else": "Run this block when the if condition was false.",
	"for": "Loop that repeats with a counter.",
	"while": "Loop that repeats as long as the condition is true.",
	"switch": "Pick one of many branches based on a value.",
	"break": "Exit the current loop or switch right now.",
	"continue": "Skip to the next loop iteration.",
	# Pascal
	"begin": "Starts a block of statements. Matched by end.",
	"end": "Closes a begin block (or a record or case).",
	"program": "The first line of a Pascal program. Names it.",
	"unit": "A separate module of Pascal code with an interface and implementation.",
	"uses": "Lists the units this code needs, like include in C.",
	"var": "Declares variables.",
	"procedure": "A routine that does something but returns no value.",
	"function": "A routine that returns a value.",
	"record": "Pascal's version of a struct.",
	"repeat": "Starts a loop that runs at least once. Ends with until.",
	"until": "Ends a repeat loop. The loop stops when the condition is true.",
	"then": "Follows an if condition. The code after it runs when true.",
	"downto": "Makes a for loop count down instead of up.",
	"div": "Integer division.",
	"mod": "Remainder after division.",
	"setup": "Arduino: runs once when the board powers on or resets.",
	"loop": "Arduino: runs over and over forever after setup.",
	"pinmode": "Sets a pin as INPUT or OUTPUT. pinMode(13, OUTPUT).",
	"digitalwrite": "Sets an output pin HIGH or LOW. Turns an LED on or off.",
	"digitalread": "Reads a pin: HIGH or LOW. Used for buttons.",
	"analogread": "Reads a voltage on an analog pin as a number, 0 to 1023 on classic Arduinos.",
	"delay": "Pauses the program for that many milliseconds.",
	"serial": "The USB serial connection. Serial.println() prints to your computer.",
}

const GD_DATA := {
	"func": "Defines a function. func jump(): runs its indented block when called.",
	"var": "Declares a variable. var speed = 5. Add a type with var speed: int = 5.",
	"const": "A value that can never change after it is set.",
	"static": "Marks a function or variable that belongs to the class itself, not to one object.",
	"extends": "Says which class this script builds on, like extends Node2D. Your script gets all of that class's features.",
	"class_name": "Gives this script a global name so other scripts can use it as a type.",
	"class": "Defines a small class inside the script file.",
	"signal": "Declares an event this object can announce. Other objects connect to it and react.",
	"enum": "A named list of constants, like enum State {IDLE, RUN, JUMP}.",
	"await": "Pause this function until a signal fires or a coroutine finishes, then keep going.",
	"match": "GDScript's switch. Picks the branch whose pattern fits the value.",
	"if": "Run the indented block only when the condition is true.",
	"elif": "Else-if. Checked only when the earlier if conditions were false.",
	"else": "Runs when none of the earlier if or elif conditions were true.",
	"for": "Loop over a range, array or dictionary. for i in range(5): runs 5 times.",
	"while": "Repeat the block as long as the condition stays true.",
	"break": "Exit the current loop right now.",
	"continue": "Skip to the next loop iteration.",
	"pass": "Does nothing. A placeholder for an empty block.",
	"return": "Leave the function, optionally handing back a value.",
	"in": "Checks membership (if x in list) or walks a collection (for x in list).",
	"is": "Checks a type. if body is Player: is true when body is a Player.",
	"as": "Converts to a type, like node as Sprite2D. Gives null if it does not fit.",
	"and": "True only when both sides are true. Same as &&.",
	"or": "True when at least one side is true. Same as ||.",
	"not": "Flips true to false and false to true. Same as !.",
	"self": "This object, the one running the current script.",
	"true": "The boolean yes value.",
	"false": "The boolean no value.",
	"null": "No value. Nothing is stored here.",
	"void": "Used in -> void to say a function returns nothing.",
	"preload": "Loads a resource when the script compiles. Needs a constant path.",
	"load": "Loads a resource while the game runs. The path can change.",
	"onready": "@onready: fills the variable once the node is in the scene tree, so $Child paths work.",
	"export": "@export: shows the variable in the Inspector so you can edit it without code.",
	"tool": "@tool: makes the script run inside the editor too.",
	"super": "Calls the parent class's version of this function.",
	"_ready": "Called once when the node and its children are in the scene tree. Good for setup.",
	"_process": "Called every frame. delta is the seconds since the last frame.",
	"_physics_process": "Called at a fixed rate for physics. Use it for movement and collisions.",
	"_input": "Called for every input event (touch, key, mouse).",
	"_unhandled_input": "Like _input, but only for events nothing else used.",
	"_init": "The constructor. Runs when the object is created, before it is in the scene.",
	"delta": "Seconds since the last frame. Multiply speeds by it so movement is frame-rate independent.",
	"print": "Writes values to the Output panel. Handy for debugging.",
	"add_child": "Attaches a node as a child of this one.",
	"queue_free": "Deletes this node safely at the end of the frame.",
	"instantiate": "Makes a new copy of a scene so you can add_child it.",
	"connect": "Hooks a function up to a signal: button.pressed.connect(my_func).",
	"emit": "Fires a signal: died.emit(). Everything connected to it runs.",
	"get_node": "Finds a node by path. $Name is a shortcut for get_node(\"Name\").",
	"get_tree": "Gives the SceneTree: use it to change scenes, pause or quit.",
	"vector2": "A pair of numbers (x, y). Used for positions, sizes and directions.",
	"vector3": "Three numbers (x, y, z) for 3D positions and directions.",
	"node": "The base building block of every Godot scene.",
	"array": "An ordered list of values.",
	"dictionary": "Key and value pairs, like {\"hp\": 10}.",
	"int": "A whole number type.",
	"float": "A number with a decimal part.",
	"bool": "A true or false type.",
	"string": "A piece of text.",
	"range": "Makes a sequence of numbers for loops: range(5) gives 0 to 4.",
	"len": "Length of an array, string or dictionary.",
	"randi": "A random whole number.",
	"randf": "A random float between 0 and 1.",
	"lerp": "Blend between two values. lerp(a, b, 0.5) is the midpoint.",
	"clamp": "Keeps a value between a minimum and a maximum.",
	"assert": "Stops with an error if the condition is false. A debug safety check.",
}

static func lookup(word: String, ext: String = "") -> String:
	var w := word.to_lower()
	if ext == "gd":
		return GD_DATA.get(w, "")
	if DATA.has(w):
		return DATA[w]
	return register_info(w)

static func register_info(w: String) -> String:
	match w:
		"sp":
			return "Stack pointer. Points at the top of the stack."
		"xzr", "wzr":
			return "Zero register. Always reads as 0, and writes are ignored."
		"lr":
			return "Link register (x30). Holds the return address."
		"fp":
			return "Frame pointer (x29). Marks the current function's stack frame."
	if w.length() >= 2 and (w[0] == "x" or w[0] == "w") and w.substr(1).is_valid_int():
		var n := int(w.substr(1))
		if n > 30:
			return ""
		var text := ""
		if w[0] == "x":
			text = "64-bit register number %d." % n
		else:
			text = "32-bit lower half of x%d." % n
		if n <= 7:
			text += " Registers 0 to 7 carry function arguments. x0 also carries the return value."
		elif n == 8:
			text += " On Linux it holds the syscall number."
		elif n == 29:
			text += " Frame pointer."
		elif n == 30:
			text += " Link register: the return address."
		return text
	return ""
