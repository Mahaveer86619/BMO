# BMO Pico firmware workflow — MicroPython + mpremote
#
# One-time setup: `mise install` from the repo root (puts mpremote on PATH).
#
# Usage (run from repo root or from firmware/):
#   make -C firmware help

# auto = first USB serial device. Pass PORT=COM5 (Windows) or PORT=/dev/ttyACM0 (Linux)
# when VC-02's CH340 is also plugged in and auto picks the wrong one.
PORT ?= auto
CONNECT := connect $(PORT)

.PHONY: help port ls monitor run upload put reset hard-reset

help:
	@echo "make port                                  - list serial devices mpremote can see"
	@echo "make ls                                     - list files currently on the board"
	@echo "make monitor                                - open serial REPL (Ctrl-] to exit)"
	@echo "make run FILE=tests/01_oled_test.py         - run a script live, nothing saved to flash"
	@echo "make upload                                  - copy lib/ + main.py to the board, then reset into it"
	@echo "make put SRC=lib/sh1106.py [DST=sh1106.py] - copy one arbitrary file to the board"
	@echo "make reset                                   - soft reset (Ctrl-D equivalent, re-runs main.py)"
	@echo "make hard-reset                              - hard reset via DTR toggle"

port:
	mpremote connect list

ls:
	mpremote $(CONNECT) fs ls

monitor:
	mpremote $(CONNECT) repl

run:
	@if [ -z "$(FILE)" ]; then echo "Usage: make run FILE=tests/01_oled_test.py"; exit 1; fi
	mpremote $(CONNECT) run $(FILE)

put:
	@if [ -z "$(SRC)" ]; then echo "Usage: make put SRC=lib/sh1106.py [DST=sh1106.py]"; exit 1; fi
	mpremote $(CONNECT) fs cp $(SRC) :$(if $(DST),$(DST),$(notdir $(SRC)))

upload:
	@if [ -d lib ] && [ -n "$$(ls -A lib 2>/dev/null)" ]; then \
		mpremote $(CONNECT) fs cp -r lib :lib; \
	fi
	@if [ -f main.py ]; then \
		mpremote $(CONNECT) fs cp main.py :main.py + soft-reset; \
	else \
		echo "No firmware/main.py yet — nothing to boot into. Use 'make run FILE=...' to try individual test scripts."; \
	fi

reset:
	mpremote $(CONNECT) soft-reset

hard-reset:
	mpremote $(CONNECT) reset
