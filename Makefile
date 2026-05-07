SHELL := /bin/bash
UID := $(shell id -u)
GID := $(shell id -g)

.PHONY : clean build build-all
.DEFAULT_GOAL := build-all

ARCHS := amd64 arm64
PROXY_URL = "http://100.64.0.2:11080"
IMAGE_VERSION = 1.39.0

# 生成平台目标
define make_arch_target
.PHONY: build-$(1)
build-$(1):
	docker build --pull --platform linux/$(1) --no-cache \
      --build-arg ALL_PROXY=$(PROXY_URL) \
      --build-arg HTTP_PROXY=$(PROXY_URL) \
      --build-arg HTTPS_PROXY=$(PROXY_URL) \
      --build-arg NO_PROXY="localhost,100.64.0.1,*.cn,mirrors.tuna.tsinghua.edu.cn,sr.paodingai.com,ports.ubuntu.com,archive.ubuntu.com" \
      --tag=registry.cheftin.cn/p/open-websearch-$(1):latest \
      --tag=registry.cheftin.cn/p/open-websearch-$(1):$(IMAGE_VERSION) .
endef

# 为每个平台和每个版本生成目标
$(foreach arch,$(ARCHS),$(eval $(call make_arch_target,$(arch))))

# 同步构建所有版本和平台
build-all: $(foreach arch,$(ARCHS),build-$(arch))

publish-latest:
	docker push "registry.cheftin.cn/p/open-websearch-amd64:latest" && \
	docker push "registry.cheftin.cn/p/open-websearch-arm64:latest" && \
	docker push "registry.cheftin.cn/p/open-websearch-amd64:$(IMAGE_VERSION)" && \
	docker push "registry.cheftin.cn/p/open-websearch-arm64:$(IMAGE_VERSION)" && \
	docker buildx imagetools create -t "registry.cheftin.cn/p/open-websearch:$(IMAGE_VERSION)" \
        "registry.cheftin.cn/p/open-websearch-amd64:$(IMAGE_VERSION)" \
        "registry.cheftin.cn/p/open-websearch-arm64:$(IMAGE_VERSION)" && \
	docker buildx imagetools create -t "registry.cheftin.cn/p/open-websearch:latest" \
        "registry.cheftin.cn/p/open-websearch-amd64:latest" \
        "registry.cheftin.cn/p/open-websearch-arm64:latest"

clean:
	@echo

.PHONY: list
list:
	@LC_ALL=C $(MAKE) -pRrq -f $(firstword $(MAKEFILE_LIST)) : 2>/dev/null | awk -v RS= -F: '/(^|\n)# Files(\n|$$)/,/(^|\n)# Finished Make data base/ {if ($$1 !~ "^[#.]") {print $$1}}' | sort | grep -E -v -e '^[^[:alnum:]]' -e '^$@$$'
