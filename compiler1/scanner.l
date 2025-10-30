/**
Name: Hailey Hudson
Date: 02/13/2025
CS 370
Compiler 1
scanner.l
**/

%{
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#ifndef LEXONLY

#include "y.tab.h"

#else

typedef union { int ival; char* str; } yystype;
#define YYSTYPE yystype
yystype yylval;

#endif
%}

%option yylineno

/****TOKENS*****/
%%

"program" { return KWPROGRAM; /* if the word "program" is found in the progran then it is assigned the token KWPROGRAM*/ }
"call" { return KWCALL; /* if the word "call" is found in the progran then it is assigned the token KWCALL */ }
"{" { return LBRACE; /* if the a { is found in the progran then it is assigned the token LBRACE*/}
"}" { return RBRACE; /* if the a } is found in the progran then it is assigned the token RBRACE*/ }
"(" { return LPAREN; /* if the a ( is found in the progran then it is assigned the token LPAREN*/}
")" { return RPAREN; /* if the a ) is found in the progran then it is assigned the token RPAREN*/}
";" { return SEMICOLON; /* if the a ; is found in the progran then it is assigned the token SEMICOLON*/}

[ \t\n\r]+ {/*skipping white space */}

[a-zA-Z_][a-zA-Z0-9_]* {
	yylval.str = strdup(yytext); /* If there is a string input and it does not fall into any of the tokens above, it is assigned an ID*/
	return ID;
}

\"[^\"]*\" { 
	yylval.str = strdup(yytext); /* If the scanner finds a set of double quotes with characters or empty in between, it is assigned a STRING*/
	return STRING;
}

%%


