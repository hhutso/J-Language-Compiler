/**
Name: Hailey Hudson
Date: 02/13/2025
CS 370
Compiler 1
parser.y
**/
/****
Grammer:

wholeprogram -> program
program -> KWPROGRAM LBRACE statements RBRACE
statements-> statement statements | empty
statement -> funcall
funcall -> KWCALL ID LPAREN STRING RPAREN SEMICOLON

****/

/***Header***/
%{

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

int yyerror(char *s);
int yylex(void);

char* savedStrings[100];
int lastStringIndex = 0;

int addString(const char *str);
void generateDataSection();

%}
/* token value data types */
%union { int ival; char* str; }

/*Starting non-terminal*/
%start wholeprogram
%type <str> program statements statement funcall

%token <ival> KWPROGRAM KWCALL SEMICOLON LPAREN RPAREN LBRACE RBRACE
%token <str> ID STRING

%%
/****Production Rules****/

wholeprogram: program
	    {
	    	/* The following code prints out the following x86-64 asssembly code that sets up the registers to be used*/
		printf("#\n# Data Section\n#\n");
		generateDataSection();
		printf("#\n# Code section\n#\n");
		printf("\t.text\n\t.globl  main\nmain:\n");
		printf("\tpushq\t%%rbp\n");
		printf("\tmovq\t%%rsp, %%rbp\n");
		printf("%s", $1); /* This line prints out the call to the function printf as well as the string to be printed as it is stored in the assembly code*/
		printf("\tmovl\t$0, %%eax\n");
		printf("\tleave\n\tret\n");
		printf("\t.section\t.note.GNU-stack,\"\",@progbits\n");

	    }
	;

program: KWPROGRAM LBRACE statements RBRACE
       {
		$$ = $3; /* This passes the code of statements to program*/
       }
	;

statements: /*empty*/
	  { $$ = "";}
	| statement statements
	 {
		$$ = (char*) malloc(strlen($1) + strlen($2) + 1); /* This line allocates memory to store the assembly code*/
		sprintf($$, "%s%s", $1, $2);	
	 }
	;

statement: funcall
	 {
		$$ = $1; /* This passes the code of funcall to program */
	 }
	;

funcall: KWCALL ID LPAREN STRING RPAREN SEMICOLON
       {
	int sid = addString($4);
	$$ = (char*) malloc(128); /* This line allocates memory to store the assembly code*/
	sprintf($$, "\tleaq\t.SC%d(%%rip), %%rdi\n\tcall\t%s@PLT\n", sid, $2);
       }
	;
%%

/****FUNCTIONS****/

extern FILE *yyin;

int addString(const char *str)
{
	if (lastStringIndex < 100){
		savedStrings[lastStringIndex] = strdup(str); /* This code was taken from lab 4 assignment to store strings, changes is that it returns the lastString Index in the function */
		return lastStringIndex++; 
	}

	exit(1);
}//end of addString

void generateDataSection()
{
	printf("\t.section\t.rodata\n");
	/* This code prints out the stored strings from the program at the top of the assembly code*/
	for(int i = 0; i < lastStringIndex; i++){
		printf(".SC%d:\t.string\t %s\n", i, savedStrings[i]);
	}
	printf("\n");
}//end of generateDataSection

int main(int argc, char **argv)
{
	/* This is the main function that allows the file to be opened and compiled by my compiler*/
	if (argc == 2){
		yyin = fopen(argv[1], "r");
		if(!yyin){
			printf("Error: unable to open file (%s)\n", argv[1]);
			return (1);
		}
	}
	return(yyparse());
}//end of main

extern int yylineno;

int yyerror(char *s)
{
	fprintf(stderr, "Error: line %d: %s\n", yylineno, s);
	return 0;
}//end of yyerror

int yywrap()
{
	return (1);
}//end of yywrap
