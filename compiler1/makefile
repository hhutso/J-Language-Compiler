CFLAGS = -Wall -Wno-unused-function 
CC = gcc

all: jc
y.tab.c: parser.y
	yacc -d parser.y
lex.yy.c: scanner.l y.tab.c
	lex scanner.l
jc: lex.yy.o y.tab.o
	gcc -o jc y.tab.o lex.yy.o
test: jc
	./jc hello.j > hello.s
	gcc -o hello hello.s
	./hello
clean:
	rm -f lex.yy.c jc hello y.tab.c y.tab.h  hello.s *.o
	
