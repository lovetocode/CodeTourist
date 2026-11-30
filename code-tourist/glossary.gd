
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
}

static func lookup(word: String) -> String:
	var w := word.to_lower()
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
