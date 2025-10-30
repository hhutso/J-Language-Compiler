CFLAGS = -Wall -Wno-unused-function -g
CC = gcc

all: jc
y.tab.c: parser.y
	yacc -d parser.y
lex.yy.c: scanner.l y.tab.c
	lex scanner.l
symtable.o: symtable.c symtable.h
	gcc -c symtable.c
astree.o: astree.c astree.h
	gcc -c astree.c
jc: lex.yy.o y.tab.o symtable.o astree.o
	gcc -o jc y.tab.o lex.yy.o symtable.o astree.o
test: jc
	./jc hello.j
	gcc -o hello hello.s
	./hello
dflag: jc
	./jc -d hello.j
tflag: jc
	./jc -t hello.j
memcheck: jc hello.j
	valgrind --track-origins=yes --leak-check=full --show-leak-kinds=all ./jc hello.j
clean:
	rm -f lex.yy.c jc hello y.tab.c y.tab.h  hello.s *.o
	
