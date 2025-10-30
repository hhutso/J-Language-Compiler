/**
Name: Hailey Hudson
Date: 03/20/2025
CS 370
Compiler 3
parser.y
**/

/****
Grammer:

wholeprogram -> globals functions program 
program -> KWPROGRAM LBRACE statements RBRACE
functions -> function functions | empty 
function -> KWFUNCTION ID LPAREN parameters RPAREN LBRACE statements RBRACE    
statements-> statement statements | empty 
statement -> funcall | assignment 						
funcall -> KWCALL ID LPAREN arguments RPAREN SEMICOLON 
assignment -> ID EQUALS expression SEMICOLON 					
arguments -> empty | argument | argument COMMA arguments
argument -> STRING | expression 						
expression -> NUMBER | ID | expression ADDOP expression 			

globals -> empty | KWGLOBAL vardecl SEMICOLON globals 				
vardecl -> KWINT ID | KWSTRING ID 						
parameters -> empty | paramdecl | paramdecl COMMA paraments
paramdecl -> KWINT ID | KWSTRING ID 						

****/

/***Header***/
%{

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "symtable.h"

int yyerror(char *s);
int yylex(void);

char* savedStrings[100];
int lastStringIndex = 0;

int addString(const char *str);
void generateDataSection();

int argNum = 0;
char *argRegStr[] = {"%rdi", "%rsi", "%rdx", "%rcx", "%r8", "%r9"};

Symbol** symtable;

int debug = 0;

%}
/* token value data types */
%union { int ival; char* str; }

/*Starting non-terminal*/
%start wholeprogram
%type <str> globals program functions function statements statement funcall assignment arguments argument expression vardecl parameters paramdecl 

%token <ival> KWPROGRAM KWFUNCTION KWGLOBAL KWCALL SEMICOLON LPAREN RPAREN LBRACE RBRACE COMMA KWINT KWSTRING EQUALS
%token <str> ID STRING ADDOP
%token <ival> NUMBER

%left ADDOP

%%
/****Production Rules****/


wholeprogram: globals functions program
	    {
//		symtable = newSymbolTable();
//		if (!symtable) { fprintf(stderr, "symtable failed\n"); exit(1); }
		if (debug) fprintf(stderr, "whole program: globals functions program\n");
		printf("#\n# Data Section\n#\n");
		generateDataSection();
		
		printf("#\n# Function Section\n#\n");
		printf("%s\n", $2);
		
		printf("#\n# Code Section\n#\n");
		printf("\t.text\n\t.globl  main\nmain:\n");
		printf("\tpushq\t%%rbp\n");
		printf("\tmovq\t%%rsp, %%rbp\n");
		printf("%s", $3);
		printf("\tmovl\t$0, %%eax\n");
		printf("\tleave\n\tret\n");
		printf("\t.section\t.note.GNU-stack,\"\", @progbits\n");
		if ($2) { free($2); $2 = NULL; }
		if ($3) { free($3); $3 = NULL; }

	    }
	;

program: KWPROGRAM LBRACE statements RBRACE
       {
		if (debug) fprintf(stderr, "program\n");
		$$ = $3; /* This passes the code of statements to program*/
       }
	;

functions: /*empty"*/
	  { 	if (debug) fprintf(stderr, "functions: empty\n");
		$$ = strdup("");}
	| function functions
	  {
	  	if (debug) fprintf(stderr, "functions: function functions\n");
		char *code = (char*) malloc(strlen($1) + strlen($2) + 24);
		strcpy(code, $1);
		strcat(code, $2);
		$$ = code;
		free($1);
		free($2);
	  }
	;

function: KWFUNCTION ID LPAREN parameters RPAREN LBRACE statements RBRACE
	{
		if (debug) fprintf(stderr, "function rule\n");
		char *code = (char*) malloc(strlen($2) + strlen($7) + 512);
		if (!code) { fprintf(stderr, "Malloc failed in function rule \n"); exit(1);}
		snprintf(code, strlen($2) + strlen($7) + 600, "\n.globl\t%s\n%s:\n\tpushq\t%%rbp\n\tmovq\t%%rsp, %%rbp\n%smovl\t$0, %%eax\n\tleave\n\tret\n\n", $2, $2, $7);
		$$ = code;
		free($7);
		free($2);
		
	}
	 ;

statements: /*empty*/
	  { 	if (debug) fprintf(stderr, "statements: empty\n");
		$$ = strdup("");}
	| statement statements
	 {
	 	if (debug) fprintf(stderr,"statements: statment statments\n");
		char *code = (char*) malloc(strlen($1) + strlen($2) + 64);
		strcpy(code, $1);
		strcat(code, $2);
		$$ = code;
		free($1);
		free($2); 
	 }
	;

statement: funcall
	 {
		if (debug) fprintf(stderr, "statement: funcall\n");
		$$ = $1; /* This passes code of funcall to statement */
	 }
	 | assignment
	 {
		if (debug) fprintf(stderr, "statement: assignment\n");
		$$ = $1; /* This passes the code of assignment to statement */
	 }
	;

funcall: KWCALL ID LPAREN arguments RPAREN SEMICOLON
       {
       		if (debug) fprintf(stderr, "function call\n");
		char *code  = (char*) malloc(strlen($4) + 128);
		sprintf(code, "%s\tcall\t%s@PLT\n", $4, $2);
		$$ = code;
		argNum = 0; 
		free($2);
		free($4);
       }
	;

assignment: ID EQUALS expression SEMICOLON
	  {
	  	if (debug) fprintf(stderr, "assignment rule, assigned %s\n", $1);
		if ($1 == NULL){ fprintf(stderr, "Error: Undefined\n"); exit(1);}
		if (!symtable) { fprintf(stderr, "Error: symtable is null before findSymbol in assignment\n"); exit(1); }
	  	Symbol* sym = findSymbol(symtable, $1);
		if (!sym){
			fprintf(stderr, "Error: Undefined variable %s.\n", $1);
			exit(1);
		}
		
		char *code = (char*) malloc(strlen($1) + strlen($3) + 128); 
		if (!code) {fprintf(stderr, "Malloc failed in assignment\n"); exit(1);}
		sprintf(code, "%s\tmovl\t%%eax, %s(%%rip)\n", $3, $1); 
		$$ = code;
		free($1);
		free($3);
	  }
	 ;
	 
arguments: /*empty*/
	  { 	if (debug) fprintf(stderr, "arguments: empty\n");
		$$ = strdup("");}
	| argument 
	  {
		if (debug) fprintf(stderr, "arguments: argument\n");
		$$ = $1; /* This passes the code of argument to arguments */
	  }
	| argument COMMA arguments
	  {
	  	if (debug) fprintf(stderr, "argument COMMA arguments\n");
		char *code = (char*) malloc(strlen($1) + strlen($3) + 64);
		strcpy(code, $1);
		strcat(code, $3);
		$$ = code;
		free($1);
		free($3);
	  }
	;

argument: STRING
	 {
	 	if (debug) fprintf(stderr, "arg: STRING\n");
		int sid = addString($1);
		char *code = (char*) malloc(128);
		sprintf(code, "\tleaq\t.SC%d(%%rip), %s\n", sid, argRegStr[argNum]);
		argNum++;
		$$ = code;
		free($1);
	 }
	| expression
	 {
	 	if (debug) fprintf(stderr, "argument: expression\n");
		char *code = (char*) malloc(strlen($1) + 64);
		sprintf(code, "%s\tmovq\t%%rax, %s\n", $1, argRegStr[argNum]);
		argNum++;
		$$ = code;
		free($1);
	 }
	;

expression: NUMBER
	    {
	    	if (debug) fprintf(stderr, "expr: NUMBER, number is (%d)\n", $1);
		char *code = (char*) malloc(64);
		sprintf(code, "\tmovl\t$%d, %%eax\n", $1);
		$$ = code; 
	    }
	 | ID
	    {  	 
	    	if (debug) fprintf(stderr, "expre: ID\n");
		if ($1 == NULL){ fprintf(stderr, "Error: undefined variable\n"); exit(1); }
		if (!symtable) { fprintf(stderr, "Error: symbol table is null before findSymbol in expr id\n"); exit(1); }
	    	Symbol* sym = findSymbol(symtable, $1);
		if (!sym){
			fprintf(stderr, "Error: Undefined variable %s.\n", $1);
			exit(1);
		}
		
		char *code = (char*) malloc(strlen($1) + 64); 
		sprintf(code, "\tmovl\t%s(%%rip), %%eax\n", $1); //load global variable
		$$ = code;
		free($1);
	    }
	 | expression ADDOP expression
	    {
	 	if (debug) fprintf(stderr, "ADDOP, %s\n", $2);
		char *code = (char*) malloc(strlen($1) + strlen($3) +512);
		sprintf(code, "%s\tpushq\t%%rax\n%s\tpopq\t%%rcx\n", $1, $3);
		if (strcmp($2, "+") == 0){
			strcat(code, "\taddl\t%ecx, %eax\n");
		}
		else if (strcmp($2, "-") == 0){
			strcat(code, "\tsubl\t%eax, %ecx\n\tmovl\t%ecx, %eax\n");
		}
		$$ = code;
		free($1);
		free($2);
		free($3);
	    }
	;
	
globals: /*empty*/
	{ 	if (debug) fprintf(stderr, "globals: empty\n");
		$$ = "";}
	| KWGLOBAL vardecl SEMICOLON globals
	  {
	  	if (debug) fprintf(stderr, "globals\n");
	  	$$ = "";
	  }
	;
	
vardecl: KWINT ID
	 { 
	 	if (debug) fprintf(stderr, "vardecl: KWINT ID\n");
		
		addSymbol(symtable, $2, S_GLOBAL, T_INT, 0, 0, K_GLOBAL);
		free($2); 
	 }
	| KWSTRING ID
	 { 	
		if (debug) fprintf(stderr, "vardecl: KWSTRING ID\n");
	 
	 	addSymbol(symtable, $2, S_GLOBAL, T_STRING, 0, 0, K_GLOBAL);
		free($2); 
	 }
	;
	
parameters: /*empty*/
	   { 	if (debug) fprintf(stderr, "parameters: empty\n");
		$$ = "";}
	  | paramdecl
	    {
		if (debug) fprintf(stderr, "parameters: paramdecl\n");
	    	$$ = ""; /* This passes the code of paramdecl to parameters */
	    }
	  | paramdecl COMMA parameters
	    {
	    	if (debug) fprintf(stderr, "parameters: paramdecl COMMA parameters\n");
		
		$$ = "";	    
	    }
	  ;
	  
paramdecl: KWINT ID
	  { 
	  	if (debug) fprintf(stderr, "paramdecl: KWINT ID\n");
	  	$$ = "";
	  }
	| KWSTRING ID
	  { 
		if (debug) fprintf(stderr, "paramdecl: KWSTRING ID\n");
		$$ = "";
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
	printf("#\n# Global Variables\n#\n");
	printf("\n\t.section\t.data\n");
	SymbolTableIter iterator;
	iterator.index = -1;
	Symbol* sym;
	while((sym = iterSymbolTable(symtable, &iterator)) != 0){
		if (!sym->name){
			fprintf(stderr, "Symbol has no name!\n");
			continue;
		}
		printf("\t.comm\t%s, 4, 4\n", sym->name);
	}
	printf("\n");
}//end of generateDataSection

int main(int argc, char **argv)
{
	symtable = newSymbolTable();
	if (!symtable){ fprintf(stderr, "symtable is null in main \n"); exit(1); }
	/* This is the main function that allows the file to be opened and compiled by my compiler*/
	if (argc == 2){
		yyin = fopen(argv[1], "r");
		if(!yyin){
			printf("Error: unable to open file (%s)\n", argv[1]);
			return (1);
		}
	}
	int test;
	test = yyparse();
	if (test) {
		fprintf(stderr, "Parsing failed\n");
	}
	fclose(yyin);
//	yylex_destroy();
	freeAllSymbols(symtable);
	free(symtable);
	symtable = NULL;
	return test;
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
