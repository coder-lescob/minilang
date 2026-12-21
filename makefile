AS := as
LD := ld
DBG := gdb

FLAGS := -g

SRC    := src
BUILD  := build

SRCS   := $(wildcard $(SRC)/*.s)
OBJS   := $(patsubst %.s,$(BUILD)/%.o,$(SRCS))
TARGET := $(BUILD)/minic

LOG := >>/dev/stderr

$(BUILD)/%.o: %.s 
	@mkdir -p $(dir $@)
	@echo AS $@ $(LOG)
	@$(AS) $(FLAGS) $< -o $@

build: $(OBJS)
	@echo AS $(TARGET) $(LOG)
	@$(LD) $(OBJS) -o $(TARGET)

run: clean build
	@$(TARGET) $(ARGS)

debug: clean build
	@$(DBG) --args $(TARGET) $(ARGS)

watch:
	@watch -n0.5 xxd -g10 -c10 "tests/$(TEST).mlg.res"

test: clean build
	@$(TARGET) $(ARGS) < "tests/$(TEST).mlg" > "tests/$(TEST).mlg.res"
	@xxd -g10 -c10 "tests/$(TEST).mlg.res"

clean:
	@rm -r $(BUILD)
	@echo clean builds $(LOG)
