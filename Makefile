VPATH = src:build

build/forth: src/forth.asm
	mkdir -p build
	nasm -felf32 -F dwarf -g -o build/forth.o src/forth.asm
	ld -no-pie --omagic -m elf_i386 -o build/forth build/forth.o

build: build/forth
	@echo '>Building:'

test: build
	@echo '>Running tests:'
	python -m unittest discover -v tests/
	@#touch build/test # Uncomment for cached tests

watch:
	find src/ | entr sh -c 'tput reset; make -s test'

run: build
	@echo '>Running program:'
	cat ./src/forth.fs - | ./build/forth

all: build test

clean:
	@echo '>Cleaning:'
	rm -rf build

.PHONY: run clean
