CFLAGS = -Wall -Wno-unused-function -g
CC = gcc

all: jc
y.tab.c: parser.y
	yacc -d parser.y
lex.yy.c: scanner.l y.tab.c
	lex scanner.l
symtable.o: symtable.c symtable.h
	gcc -c symtable.c
jc: lex.yy.o y.tab.o symtable.o
	gcc -o jc y.tab.o lex.yy.o symtable.o
test: jc
	./jc hello.j > hello.s
	gcc -o hello hello.s
	./hello
memcheck: jc hello.j
	valgrind --track-origins=yes --leak-check=full --show-leak-kinds=all ./jc hello.j
clean:
	rm -f lex.yy.c jc hello y.tab.c y.tab.h  hello.s *.o
	
