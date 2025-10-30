/**
Name: Hailey Hudson
Date: 03/01/2025
CS 370
Compiler 2
parser.y
**/
/****
Grammer:

wholeprogram -> functions program
program -> KWPROGRAM LBRACE statements RBRACE
functions -> function functions | empty
function -> KWFUNCTION ID LPAREN RPAREN LBRACE statements RBRACE
statements-> statement statements | empty
statement -> funcall
funcall -> KWCALL ID LPAREN arguments RPAREN SEMICOLON 
arguments -> empty | argument | argument COMMA arguments
argument -> STRING | expression
expression -> NUMBER | expression PLUS expression 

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

int argNum = 0;
char *argRegStr[] = {"%rdi", "%rsi", "%rdx", "%rcx", "%r8", "%r9"};

%}
/* token value data types */
%union { int ival; char* str; }

/*Starting non-terminal*/
%start wholeprogram
%type <str> program functions function statements statement funcall arguments argument expression

%token <ival> KWPROGRAM KWFUNCTION KWCALL SEMICOLON LPAREN RPAREN LBRACE RBRACE COMMA PLUS
%token <str> ID STRING
%token <ival> NUMBER

%%
/****Production Rules****/

/*snprintf has been used instead of sprintf due to malloc errors*/

wholeprogram: functions program
	    {
	    	/* The following code prints out the following x86-64 asssembly code that sets up the registers to be used*/
		printf("#\n# Data Section\n#\n");
		generateDataSection();

		printf("#\n# Function Definitions\n#\n");
		printf("%s\n", $1);

		printf("#\n# Code section\n#\n");
		printf("\t.text\n\t.globl  main\nmain:\n");
		printf("\tpushq\t%%rbp\n");
		printf("\tmovq\t%%rsp, %%rbp\n");
		printf("%s", $2); /* This line prints out the call to the function printf as well as the string to be printed as it is stored in the assembly code*/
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

functions: /*empty"*/
	  { $$ = strdup("");}
	| function functions
	  {
		size_t test = strlen($1) + strlen($2) +1;
		$$ = (char*) malloc(test);
		snprintf($$, test, "%s%s", $1, $2);
		free($1);
		free($2);
	  }
	;

function: KWFUNCTION ID LPAREN RPAREN LBRACE statements RBRACE
	{
		size_t test = strlen($2) + strlen($6) + 55;
		$$ = (char*) malloc(test);
		if (strlen($6) == 0){ /*code was used due to having malloc errors*/
			snprintf($$, test + 4, "\n.globl %s\n%s:\n\tpushq\t%%rbp\n\tmovq\t%%rsp, %%rbp\n\tleave\n\tret\n", $2, $2);
		} else {
			snprintf($$, test + 4, "\n.globl %s\n%s:\n\tpushq\t%%rbp\n\tmovq\t%%rsp, %%rbp\n%s\tleave\n\tret\n", $2, $2, $6);
		}
		free($6);
	}
	 ;

statements: /*empty*/
	  { $$ = strdup("");}
	| statement statements
	 {
		size_t test = strlen($1) + strlen($2) +1;
		$$ = (char*) malloc(test); /* This line allocates memory to store the assembly code*/
		snprintf($$, test,  "%s%s", $1, $2);
		free($1);
		free($2);	
	 }
	;

statement: funcall
	 {
		$$ = $1; /* This passes the code of funcall to program */
	 }
	;

funcall: KWCALL ID LPAREN arguments RPAREN SEMICOLON
       {
	size_t test = strlen($4) + 64 + strlen($2);
	$$ = (char*) malloc(test); /* This line allocates memory to store the assembly code*/
	snprintf($$, test,  "%s\tcall\t%s\n", $4, $2);
	free($4);
       }
	;

arguments: /*empty*/
	  { $$ = strdup("");}
	| argument 
	  {
		$$ = $1;
	  }
	| argument COMMA arguments
	  {
		size_t test = strlen($1) + strlen($3) + 3;
		$$ = (char*) malloc(test);
		snprintf($$, test, "%s%s", $1, $3);
		free($1);
		free($3);
	  }
	;

argument: STRING
	 {
		int sid = addString($1);
		$$ = (char*) malloc(64);
		snprintf($$, 64, "\tleaq\t.SC%d(%%rip), %%rdi\n", sid);
	 }
	| expression
	 {
		$$ = $1; /*This passes the code of expression */
	 }
	;

expression: NUMBER
	    {
		$$ = (char*) malloc(64);
		snprintf($$, 64, "\tmovl\t$%d, %%eax\n", $1);
	    }
	 | expression PLUS expression
	    {
		$$ = (char*) malloc(512);
		snprintf($$, 512, "%s\tpushq\t%%rax\n%s\tpopq\t%%rcx\n\taddl\t%%ecx, %%eax\n", $1, $3);
		free($1);
		free($3);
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
	int result = yyparse();
	if (result != 0){
	 fprintf(stderr, "Parsing failed\n");
	 return 1;
	}

return 0;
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
