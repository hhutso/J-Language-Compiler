/**
Name: Hailey Hudson
Date: 05/02/2025
CS 370
Compiler 6
parser.y
**/

/****
Grammer:

wholeprogram -> globals functions program 
program -> KWPROGRAM LBRACE statements RBRACE
functions -> function functions | empty 

function -> KWFUNCTION ID LPAREN parameters RPAREN LBRACE localvars statements RBRACE				  
statements-> statement statements | empty 
statement -> funcall | assignment | ifthenelse | whileloop | returnstmt 							
funcall -> KWCALL ID LPAREN arguments RPAREN SEMICOLON 

assignment -> ID EQUALS expression SEMICOLON | ID LBRACKET expression RBRACKET EQUALS expression SEMICOLON
arguments -> empty | argument | argument COMMA arguments
argument -> expression 	

expression -> NUMBER | ID | expression ADDOP expression | STRING  | KWRETURNVAL | ID LBRACKET expression RBRACKET 
	
globals -> empty | KWGLOBAL vardecl SEMICOLON globals 	
			
vardecl -> KWINT ID | KWSTRING ID | KWINT ID LBRACKET NUMBER RBRACKET 						
			
parameters -> empty | paramdecl | paramdecl COMMA paraments
paramdecl -> KWINT ID | KWSTRING ID 
ifthenelse -> KWIF LPAREN boolexpr RPAREN KWTHEN LBRACE statements RBRACE KWELSE LBRACE statements RBRACE 		
whileloop -> KWWHILE LPAREN boolexpr RPAREN KWDO LBRACE statements RBRACE 		
boolexpr -> expression RELOP expression							
returnstmt -> KWRETURN expression SEMICOLON

**NEW**									
localvars -> empty | localdecl SEMICOLON localvars								
localdecl-> KWINT ID | KWSTRING ID										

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
int offset = 1;

Symbol** symtable;
ASTNode* astRoot;

int debug = 0;

Symbol* symRef;

%}
/* token value data types */
%union { int ival; char* str; struct astnode_s * astnode;}

/*Starting non-terminal*/
%start wholeprogram
%type <astnode> wholeprogram globals functions program statements function parameters statement funcall assignment arguments expression argument vardecl paramdecl ifthenelse whileloop returnstmt boolexpr localvars localdecl

/* Token types */
%token <ival> KWPROGRAM KWCALL KWFUNCTION KWGLOBAL KWINT KWSTRING SEMICOLON LPAREN RPAREN LBRACE RBRACE NUMBER COMMA EQUALS KWRETURNVAL KWIF KWTHEN KWELSE KWWHILE KWDO ADDOP RELOP LBRACKET RBRACKET KWLOCAL
%token <str> ID STRING 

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

function: KWFUNCTION ID LPAREN parameters RPAREN LBRACE localvars statements RBRACE
	{
		if (debug) fprintf(stderr, "function rule\n");
		$$ = (ASTNode*) newASTNode(AST_FUNCTION);
		$$->strval = $2;
		$$->child[0] = $4;
		$$->child[1] = $8;
		$$->child[2] = $7;
		offset = 1;
		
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
	 | ifthenelse
	 {
	 	if (debug) fprintf(stderr, "statement: ifthenelse\n");
	 	$$ = $1;
	 }
	 | whileloop
	 {
	 	if (debug) fprintf(stderr, "statement: whileloop\n");
	 	$$ = $1;
	 }
	 | returnstmt
	 {
		if (debug) fprintf(stderr, "statement: return statment\n");
		$$ = $1;
	 }
	;

funcall: KWCALL ID LPAREN arguments RPAREN SEMICOLON
       {
       		if (debug) fprintf(stderr, "funcall %s\n", $2);
       		$$ = (ASTNode*) newASTNode(AST_FUNCALL);
       		$$->strval = $2;
       		$$->child[0] = $4;
       		argNum = 0;
       		
       }
	;

assignment: ID EQUALS expression SEMICOLON
	  {
	  	if (debug) fprintf(stderr, "assignment rule, assigned %s\n", $1);
	  	
	  	$$ = (ASTNode*) newASTNode(AST_ASSIGNMENT);
		symRef = findSymbol(symtable, $1);
		
		if (!symRef) {
			fprintf(stderr, "Error: variable not found: %s\n", $1);
			exit(1);
		}
		
		$$->varKind = symRef->kind;
		$$->ival = symRef->offset;
	  	$$->strval = $1;
	  	$$->child[0] = $3;
		
	  }
	  | ID LBRACKET expression RBRACKET EQUALS expression SEMICOLON
	  {
	  	if (debug) fprintf(stderr, "assignment rule, ID BRACKET\n");
	  	symRef = findSymbol(symtable, $1);
		
		if (!symRef) {
			fprintf(stderr, "Error: variable not found: %s\n", $1);
			exit(1);
		}
	  	
	  	$$ = (ASTNode*) newASTNode(AST_ASSIGNMENT);
	  	$$->strval = $1;
	  	$$->child[0] = $3;
	  	$$->child[1] = $6;
		$$->varKind = K_GLOBALARRAY;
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
		symRef = findSymbol(symtable, $1);

		if (!symRef) {
			fprintf(stderr, "Error: variable not found: %s\n", $1);
			exit(1);
		}
		
		$$->ival = symRef->offset;
		$$->varKind = symRef->kind;
		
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
	 	if (debug) fprintf(stderr, "ADDOP, %c\n", $2);
		$$ = (ASTNode*) newASTNode(AST_EXPRESSION);
		$$->ival = $2;
		$$->child[0] = $1;
		$$->child[1] = $3;
		
	    }
	 | KWRETURNVAL
	    {
	    	if (debug) fprintf(stderr, "expr: KWRETURNVAL\n");
	    	$$ = (ASTNode*) newASTNode(AST_CONSTANT);
	    	$$->valType = T_RETURNVAL;
	    	$$->ival = $1;
	    }
	 | ID LBRACKET expression RBRACKET
	    {
	    	if (debug) fprintf(stderr, "expr: ID BRACKET\n");
	    	symRef = findSymbol(symtable, $1);
		if (!symRef) {
			fprintf(stderr, "Error: variable not found: %s\n", $1);
			exit(1);
		}
	    	
	    	$$ = (ASTNode*) newASTNode(AST_VARREF);
	    	$$->strval = $1;
	    	$$->child[0] = $3;
	    	$$->varKind = K_GLOBALARRAY;
	    	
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
		symRef = findSymbol(symtable, $2);
		
		if (symRef) {
			fprintf(stderr, "Error: variable already exists: %s\n", $1);
			exit(1);
		}
		addSymbol(symtable, $2, S_GLOBAL, T_INT, 0, 0, K_GLOBAL);
	 }
	| KWSTRING ID
	 { 	
		if (debug) fprintf(stderr, "vardecl: KWSTRING ID\n");
	 	$$ = (ASTNode*) newASTNode(AST_VARDECL);
		$$->valType = T_STRING;
		$$->strval = $2;
		symRef = findSymbol(symtable, $2);
		
		if (symRef) {
			fprintf(stderr, "Error: variable already exists: %s\n", $1);
			exit(1);
		}
	 	addSymbol(symtable, $2, S_GLOBAL, T_STRING, 0, 0, K_GLOBAL);
	 }
	| KWINT ID LBRACKET NUMBER RBRACKET
	 {
	 	if (debug) fprintf(stderr, "vardecl: KWINT ID BRACKET\n");
	 	$$ = (ASTNode*) newASTNode(AST_VARDECL);
	 	$$->valType = T_INT;
	 	$$->strval = $2;
	 	$$->ival = $4 * 4;
	 	$$->varKind = K_GLOBALARRAY;
	 	symRef = findSymbol(symtable, $2);
		
		if (symRef) {
			fprintf(stderr, "Error: variable already exists: %s\n", $1);
			exit(1);
		}
	 	addSymbol(symtable, $2, S_GLOBAL, T_INT, $4, 0, K_GLOBALARRAY);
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
	  	if (debug) fprintf(stderr, "paramdecl: KWINT ID ");
		$$ = (ASTNode*) newASTNode(AST_VARDECL);
		$$->valType = T_INT;
		$$->strval = $2;
		$$->varKind = K_PARAM;
		offset++;
		$$->ival = offset * 8;
		symRef = findSymbol(symtable, $2);
		
		if (symRef) {
			fprintf(stderr, "Error: variable already exists: %s\n", $1);
			exit(1);
		}
		addSymbol(symtable, $2, S_LOCAL, T_INT, 0, offset * 8, K_PARAM);
		if (debug) fprintf(stderr, "offset: %d \n", $$->ival); 
	  }
	| KWSTRING ID
	  { 
		if (debug) fprintf(stderr, "paramdecl: KWSTRING ID ");
		$$ = (ASTNode*) newASTNode(AST_VARDECL);
		$$->valType = T_STRING;
		$$->strval = $2;
		$$->varKind = K_PARAM;
		offset++;
		$$->ival = offset * 8;
		symRef = findSymbol(symtable, $2);
		
		if (symRef) {
			fprintf(stderr, "Error: variable already exists: %s\n", $1);
			exit(1);
		}
		addSymbol(symtable, $2, S_LOCAL, T_STRING, 0, offset * 8, K_PARAM); 
		if (debug) fprintf(stderr, "offset: %d \n", $$->ival); 
	  }
	; 
	
ifthenelse: KWIF LPAREN boolexpr RPAREN KWTHEN LBRACE statements RBRACE KWELSE LBRACE statements RBRACE
	   {
	   	if (debug) fprintf(stderr, "ifthenelse\n");
	   	$$ = (ASTNode*) newASTNode(AST_IFTHEN);
	   	$$->child[0] = $3;
	   	$$->child[1] = $7;
	   	$$->child[2] = $11;
	   }
	  ;

whileloop: KWWHILE LPAREN boolexpr RPAREN KWDO LBRACE statements RBRACE
	   {
	   	if (debug) fprintf(stderr, "DO WHILE LOOP\n");
	   	$$ = (ASTNode*) newASTNode(AST_WHILE);
	   	$$->child[0] = $3;
	   	$$->child[1] = $7;
	   }
	 ;
	 
boolexpr: expression RELOP expression
	  {
	  	if (debug) fprintf(stderr, "boolexpr, %c\n", $2);
	  	$$ = (ASTNode*) newASTNode(AST_RELEXPR);
	  	$$->ival = $2;
	  	$$->child[0] = $1;
	  	$$->child[1] = $3;
	  }
	 ;
	 
returnstmt: KWRETURNVAL expression SEMICOLON
	   {
	   	if (debug) fprintf(stderr, "returnstmt\n");
	   	$$ = $2;
	   }
	 ;
	
localvars: /*empty*/
	  {	if (debug) fprintf(stderr, "localvars: empty\n");
	  	$$ = 0;
	  }
	 | KWLOCAL localdecl SEMICOLON localvars
	  {
	  	if (debug) fprintf(stderr, "localvars: localdecl SEMICOLON local vars\n");
	  	$2->next = $4;
	  	$$ = $2;
	  }
	 ;
	 
localdecl: KWINT ID
	  {
	  	if (debug) fprintf(stderr, "localdecl: KWINT ID\n");
	  	$$ = (ASTNode*) newASTNode(AST_VARDECL);
	  	$$->valType = T_INT;
	  	$$->strval = $2;
	  	$$->varKind = K_LOCAL;
	  	offset++;
		$$->ival = offset * 8;
	  	symRef = findSymbol(symtable, $2);
		
		if (symRef) {
			fprintf(stderr, "Error: variable already exists: %s\n", $1);
			exit(1);
		}
	  	addSymbol(symtable, $2, S_LOCAL, T_INT, 0, offset * 8, K_LOCAL);
	  	if (debug) fprintf(stderr, "offset: %d \n", $$->ival); 
	  }
	 | KWSTRING ID
	  {
	  	if (debug) fprintf(stderr, "localdecl: KWSTRING ID\n");
	  	$$ = (ASTNode*) newASTNode(AST_VARDECL);
	  	$$->valType = T_STRING;
	  	$$->strval = $2;
	  	$$->varKind = K_LOCAL;
	  	offset++;
		$$->ival = offset * 8;
	  	symRef = findSymbol(symtable, $2);
		
		if (symRef) {
			fprintf(stderr, "Error: variable already exists: %s\n", $1);
			exit(1);
		}
	  	addSymbol(symtable, $2, S_LOCAL, T_STRING, 0, offset * 8, K_LOCAL);
	  	if (debug) fprintf(stderr, "offset: %d \n", $$->ival); 
	  	
	  }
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
