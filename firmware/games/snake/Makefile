# Snake Game Makefile
# Uses cc65 toolchain to build 6502 assembly

# Tools
CA65 = ca65
LD65 = ld65

# Assembler flags
ASFLAGS = --cpu 6502

# Linker configuration
LDCONFIG = snake.cfg

# Source files
SRCS = snake.s graphics.s input.s game.s data.s effects.s score.s

# Object files (derived from source files)
OBJS = snake.o graphics.o input.o game.o data.o effects.o score.o

# Output binary
BIN = snake.bin

# Default target
all: $(BIN)

# Link all objects to binary
$(BIN): $(OBJS) $(LDCONFIG)
	$(LD65) -C $(LDCONFIG) -o $(BIN) $(OBJS)
	@echo "Binary size: $$(wc -c < $(BIN)) bytes"
	@ls -lh $(BIN)

# Individual object file rules
snake.o: snake.s
	$(CA65) $(ASFLAGS) -o $@ $<

graphics.o: graphics.s
	$(CA65) $(ASFLAGS) -o $@ $<

input.o: input.s
	$(CA65) $(ASFLAGS) -o $@ $<

game.o: game.s
	$(CA65) $(ASFLAGS) -o $@ $<

data.o: data.s
	$(CA65) $(ASFLAGS) -o $@ $<

effects.o: effects.s
	$(CA65) $(ASFLAGS) -o $@ $<

score.o: score.s
	$(CA65) $(ASFLAGS) -o $@ $<

# Clean build artifacts
clean:
	rm -f $(OBJS) $(BIN)

.PHONY: all clean
