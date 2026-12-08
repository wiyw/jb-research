.PHONY: setup fetch firmware decompile check

setup:
	scripts/setup.sh

fetch:
	scripts/fetch-pocs.sh

firmware:
	scripts/bootstrap.sh

decompile:
	scripts/decompile-all.sh

check:
	scripts/check.sh
