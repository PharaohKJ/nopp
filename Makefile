PREFIX ?= $(HOME)/.local
BINDIR ?= $(PREFIX)/bin

nopp: nopp.swift
	swiftc -O "$<" -o "$@"

.PHONY: install check
install: nopp
	install -d "$(BINDIR)"
	install -m 755 nopp "$(BINDIR)/nopp"

check: nopp
	./nopp --check
