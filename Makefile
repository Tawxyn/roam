OSFONTDIR ?= $(HOME)/Library/Fonts:/Library/Fonts:$(HOME)/.local/share/fonts//:/usr/local/share/fonts//:/usr/share/fonts//

DOC_SOURCES := $(wildcard docs/*.md)
DOC_PDFS := $(patsubst docs/%.md,%.pdf,$(DOC_SOURCES))

.DELETE_ON_ERROR:
.PHONY: docs
docs: $(DOC_PDFS)

%.pdf: docs/%.md docs/pandoc.yaml Makefile
	PATH="$$PATH:/Library/TeX/texbin" OSFONTDIR="$(OSFONTDIR)" \
		pandoc --defaults=docs/pandoc.yaml --output="$@" "$<"
