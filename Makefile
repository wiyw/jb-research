.PHONY: setup fetch firmware decompile diagrams check

setup:
	scripts/setup.sh

fetch:
	scripts/fetch-pocs.sh

firmware:
	scripts/bootstrap.sh

decompile:
	scripts/decompile-all.sh

diagrams:
	scripts/render-mermaid.sh

check:
	scripts/check.sh
