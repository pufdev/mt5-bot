.DEFAULT_GOAL := build

.PHONY: build test

build: script := compile.sh
test: script := test-strategy.sh

build test:
	@mkdir -p build
	@output_dir=$$(mktemp -d "$(CURDIR)/build/mt5.XXXXXXXX") && \
		printf 'Output directory: %s\n' "$$output_dir" && \
		"$(CURDIR)/scripts/$(script)" "$(CURDIR)/MQL5" "$$output_dir"
