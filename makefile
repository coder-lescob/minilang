AS := as
LD := ld
DBG := gdb

FLAGS := -g
LDFLAGS := 
ifdef STRIP
LDFLAGS += -s
endif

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

build: clean $(OBJS)
	@echo AS $(TARGET) $(LOG)
	@$(LD) $(LDFLAGS) $(OBJS) -o $(TARGET)

run: build
	@$(TARGET) $(ARGS)

debug: build
ifdef STRIP
	@echo "FATAL ERROR: no debug info present when stripping"
else
	@$(DBG) --args $(TARGET) $(ARGS)
endif

watch:
	@watch -n0.5 xxd -g10 -c10 "tests/$(TEST).mlg.res"

test: build
	@$(TARGET) $(ARGS) < "tests/$(TEST).mlg" > "tests/$(TEST).mlg.res"
	@xxd -g10 -c10 "tests/$(TEST).mlg.res"

clean:
	@rm -r $(BUILD)
	@echo clean builds $(LOG)
