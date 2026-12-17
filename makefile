AS := as
LD := ld 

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
	@$(AS) $< -o $@

build: $(OBJS)
	@echo AS $(TARGET)
	@$(LD) $(OBJS) -o $(TARGET)

run: build
	@$(TARGET) $(ARGS)

clean:
	@rm -r $(BUILD)
	@echo clean builds
