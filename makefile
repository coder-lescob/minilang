AS := as
LD := ld
DBG := gdb

FLAGS := -g

SRC    := src
BUILD  := build

SRCS   := $(wildcard $(SRC)/*.s)
OBJS   := $(patsubst %.s,$(BUILD)/%.o,$(SRCS))
TARGET := $(BUILD)/minic

$(BUILD)/$(SRC)/.%.s: $(SRC)/%.s
	@mkdir -p $(dir $@)
	@echo PC $@
	@sed "s/;/#/g" $< > $@

%.o: .%.s 
	@mkdir -p $(dir $@)
	@echo AS $@
	@$(AS) $(FLAGS) $< -o $@

build: $(OBJS)
	@echo AS $(TARGET)
	@$(LD) $(OBJS) -o $(TARGET)

run: build
	@$(TARGET) $(ARGS)

debug: clean build
	@$(DBG) --args $(TARGET) $(ARGS)

clean:
	@rm -r $(BUILD)
	@echo clean builds
