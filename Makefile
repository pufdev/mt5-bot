.DEFAULT_GOAL := build

IMAGE := mt5-bot-toolchain

.PHONY: build toolchain

toolchain:
	docker build --platform linux/amd64 -t $(IMAGE) .

build: toolchain
	@mkdir -p build
	@output_dir=$$(mktemp -d "$(CURDIR)/build/mt5.XXXXXXXX") && \
		printf 'Build output: %s\n' "$$output_dir" && \
		docker run --rm --init --network none --platform linux/amd64 \
			--user "$$(id -u):$$(id -g)" \
			--mount "type=bind,source=$(CURDIR)/MQL5,target=/src/MQL5,readonly" \
			--mount "type=bind,source=$$output_dir,target=/out" \
			$(IMAGE)
