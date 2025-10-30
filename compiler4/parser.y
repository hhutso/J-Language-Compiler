/**
Name: Hailey Hudson
Date: 04/03/2025
CS 370
Compiler 4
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
argument -> expression 						
expression -> NUMBER | ID | expression ADDOP expression | STRING 			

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
#include "astree.h"

int yyerror(char *s);
int yylex(void);

char* savedStrings[100];
int lastStringIndex = 0;

int addString(const char *str);
void generateDataSection();

int argNum = 0;
char *argRegStr[] = {"%rdi", "%rsi", "%rdx", "%rcx", "%r8", "%r9"};

Symbol** symtable;
ASTNode* astRoot;

int debug = 0;

%}
/* token value data types */
%union { int ival; char* str; struct astnode_s * astnode;}

/*Starting non-terminal*/
%start wholeprogram
%type <astnode> wholeprogram globals functions program statements function parameters statement funcall assignment arguments expression argument vardecl paramdecl

/* Token types */
%token <ival> KWPROGRAM KWCALL KWFUNCTION KWGLOBAL KWINT KWSTRING SEMICOLON LPAREN RPAREN LBRACE RBRACE NUMBER COMMA EQUALS
%token <str> ID STRING ADDOP

%left ADDOP

%%
/****Production Rules****/


wholeprogram: globals functions program
	    {

		if (debug) fprintf(stderr, "whole program: globals functions program\n");
		$$ = (ASTNode*) newASTNode(AST_PROGRAM);
		$$->child[0] = $1;
		$$->child[1] = $2;
		$$->child[2] = $3;
		astRoot = $$;

	    }
	;

program: KWPROGRAM LBRACE statements RBRACE
       {
		if (debug) fprintf(stderr, "program\n");
		$$ = $3;
       }
	;

functions: /*empty"*/
	  { 	if (debug) fprintf(stderr, "functions: empty\n");
		$$ = 0;}
	| function functions
	  {
	  	if (debug) fprintf(stderr, "functions: function functions\n");
		$1->next = $2;
		$$ = $1;
	  }
	;

function: KWFUNCTION ID LPAREN parameters RPAREN LBRACE statements RBRACE
	{
		if (debug) fprintf(stderr, "function rule\n");
		$$ = (ASTNode*) newASTNode(AST_FUNCTION);
		$$->strval = $2;
		$$->strNeedsFreed = 1;
		$$->child[0] = $4;
		$$->child[1] = $7;
		
	}
	 ;

statements: /*empty*/
	  { 	if (debug) fprintf(stderr, "statements: empty\n");
		$$ = 0;}
	| statement statements
	 {
	 	if (debug) fprintf(stderr,"statements: statment statments\n");
		$$->next = $2;
		$$ = $1;
		 
	 }
	;

statement: funcall
	 {
		if (debug) fprintf(stderr, "statement: funcall\n");
		$$ = $1;
		
	 }
	 | assignment
	 {
		if (debug) fprintf(stderr, "statement: assignment\n");
		$$ = $1;
		
	 }
	;

funcall: KWCALL ID LPAREN arguments RPAREN SEMICOLON
       {
       		if (debug) fprintf(stderr, "funcall %s\n", $2);
       		$$ = (ASTNode*) newASTNode(AST_FUNCALL);
       		$$->strval = $2;
       		$$->strNeedsFreed = 1;
       		$$->child[0] = $4;
       		argNum = 0;
       		
       }
	;

assignment: ID EQUALS expression SEMICOLON
	  {
	  	if (debug) fprintf(stderr, "assignment rule, assigned %s\n", $1);
	  	$$ = (ASTNode*) newASTNode(AST_ASSIGNMENT);
	  	$$->strval = $1;
	  	$$->strNeedsFreed = 1;
	  	$$->child[0] = $3;
		
	  }
	 ;
	 
arguments: /*empty*/
	  { 	if (debug) fprintf(stderr, "arguments: empty\n");
		$$ = 0;}
	| argument 
	  {
		if (debug) fprintf(stderr, "arguments: argument\n");
		$$ = $1;
		
	  }
	| argument COMMA arguments
	  {
	  	if (debug) fprintf(stderr, "argument COMMA arguments\n");
		$1->next = $3;
		$$ = $1;
		
	  }
	;

argument: expression
	 {
	 	if (debug) fprintf(stderr, "argument: expression\n");
		$$ = (ASTNode*) newASTNode(AST_ARGUMENT);
		$$->child[0] = $1;
		$$->ival = argNum;
		$$->strval = argRegStr[argNum];
		argNum++;
		
		
	 }
	;

expression: NUMBER
	    {
	    	if (debug) fprintf(stderr, "expr: NUMBER, number is (%d)\n", $1);
		$$ = (ASTNode*) newASTNode(AST_CONSTANT);
		$$->valType = T_INT;
		$$->ival = $1;
		
	    }
	 | ID
	    {  	 
	    	if (debug) fprintf(stderr, "expre: ID\n");
		$$ = (ASTNode*) newASTNode(AST_VARREF);
		$$->strval = $1;
		
	    }
	 | STRING
	   {	
		if (debug) fprintf(stderr, "expre: String\n");
		$$ = (ASTNode*) newASTNode(AST_CONSTANT);
		int sid = addString($1);
		$$->valType = T_STRING;
		$$->strval = $1;   
		$$->ival = sid;
	   }
	 | expression ADDOP expression
	    {
	 	if (debug) fprintf(stderr, "ADDOP, %s\n", $2);
		$$ = (ASTNode*) newASTNode(AST_EXPRESSION);
		$$->strval = $2;
		$$->child[0] = $1;
		$$->child[1] = $3;
		
	    }
	;
	
globals: /*empty*/
	{ 	if (debug) fprintf(stderr, "globals: empty\n");
		$$ = 0;}
	| KWGLOBAL vardecl SEMICOLON globals
	  {
	  	if (debug) fprintf(stderr, "globals\n");
	  	$2->next = $4;
		$$ = $2;
	  }
	;
	
vardecl: KWINT ID
	 { 
	 	if (debug) fprintf(stderr, "vardecl: KWINT ID\n");
		$$ = (ASTNode*) newASTNode(AST_VARDECL);
		$$->valType = T_INT;
		$$->strval = $2;
		addSymbol(symtable, $2, S_GLOBAL, T_INT, 0, 0, K_GLOBAL);
	 }
	| KWSTRING ID
	 { 	
		if (debug) fprintf(stderr, "vardecl: KWSTRING ID\n");
	 	$$ = (ASTNode*) newASTNode(AST_VARDECL);
		$$->valType = T_STRING;
		$$->strval = $2;
	 	addSymbol(symtable, $2, S_GLOBAL, T_STRING, 0, 0, K_GLOBAL);
	 }
	;
	
parameters: /*empty*/
	   { 	if (debug) fprintf(stderr, "parameters: empty\n");
		$$ = 0;}
	  | paramdecl
	    {
		if (debug) fprintf(stderr, "parameters: paramdecl\n");
	    	$$ = $1; /* This passes the code of paramdecl to parameters */
	    }
	  | paramdecl COMMA parameters
	    {
	    	if (debug) fprintf(stderr, "parameters: paramdecl COMMA parameters\n");
		$1->next = $3;
		$$ = $1;
		    
	    }
	  ;
	  
paramdecl: KWINT ID
	  { 
	  	if (debug) fprintf(stderr, "paramdecl: KWINT ID\n");
		$$ = (ASTNode*) newASTNode(AST_VARDECL);
		$$->valType = T_INT;
		$$->strval = $2;
		addSymbol(symtable, $2, S_LOCAL, T_INT, 0, 0, K_PARAM);
	  }
	| KWSTRING ID
	  { 
		if (debug) fprintf(stderr, "paramdecl: KWSTRING ID\n");
		$$ = (ASTNode*) newASTNode(AST_VARDECL);
		$$->valType = T_STRING;
		$$->strval = $2;
		addSymbol(symtable, $2, S_LOCAL, T_STRING, 0, 0, K_PARAM);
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
	int dFlag = 0;
	int doAssembly = 1;	
	char* inputFile = NULL;
	char* outputFile = NULL;
	FILE *outFile = stdout;
	astRoot = NULL;

	for (int i = 1; i < argc; i++){
		if (strcmp(argv[i], "-t") == 0){
			debug = 1;
		} else if (strcmp(argv[i], "-d") == 0){
			dFlag = 1;
			doAssembly = 0;
		} else if (argv[i][0] == '-'){
			fprintf(stderr, "Flag not accepted\n");
			return 1;
		} else {
			if (inputFile){
				fprintf(stderr, "Only one file supported\n");
				return 1;
			}
			inputFile = argv[i];

			if (strlen(inputFile) < 3 || strcmp(inputFile + strlen(inputFile) - 2, ".j") != 0){
				fprintf(stderr, "Must be .j file\n");
				return 1;
			}
		
			outputFile = strdup(inputFile);
			outputFile[strlen(outputFile) - 1] = 's';
		}
	}

	if (inputFile){
		yyin = fopen(inputFile, "r");
		if (!yyin){
			fprintf(stderr, "Error: Unable to open file\n");
			return 1;
		}
	} else {
		yyin = stdin;
	}

	if (doAssembly && outputFile){
		outFile = fopen(outputFile, "w");
		if (!outFile){
			fprintf(stderr, "Error: Unable to open output file\n");
			return 1;
		}
	}

	int stat;
	symtable = newSymbolTable();
	stat = yyparse();
	fclose(yyin);

	if(doAssembly && !stat){
		genDataSection(outFile, savedStrings, lastStringIndex);
		genCodeFromASTree(astRoot, 0, outFile);
	}
	else if (dFlag)
		printASTree(astRoot, 0, stdout);
	if (outFile && outFile != stdout)
		fclose(outFile); 
	freeAllSymbols(symtable);
	free(symtable);
	freeASTree(astRoot);
	yylex_destroy();
	return stat;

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
