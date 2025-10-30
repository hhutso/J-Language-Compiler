/**
Name: Hailey Hudson
Date: 03/20/2025
CS 370
Compiler 3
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

"global" { return KWGLOBAL; /*if the word "global" is found in the program then it is assigned the token KWGLOBAL*/ }
"int" { return KWINT; /*if the word "int" is found in the program then it is assigned the token KWINT*/ }
"string" { return KWSTRING; /*if the word "string" is found in the program then it is assigned the token KWSTRING*/ }
"function" { return KWFUNCTION; /*if the word "function" is found in the program then it is assigned the token KWFUNCTION*/ }
"program" { return KWPROGRAM; /* if the word "program" is found in the progran then it is assigned the token KWPROGRAM*/ }
"call" { return KWCALL; /* if the word "call" is found in the progran then it is assigned the token KWCALL */ }
"{" { return LBRACE; /* if the a { is found in the progran then it is assigned the token LBRACE*/}
"}" { return RBRACE; /* if the a } is found in the progran then it is assigned the token RBRACE*/ }
"(" { return LPAREN; /* if the a ( is found in the progran then it is assigned the token LPAREN*/}
")" { return RPAREN; /* if the a ) is found in the progran then it is assigned the token RPAREN*/}
[+-] { yylval.str = strdup(yytext); return ADDOP; /*if there is a + or - found in the program then it is assigned the token ADDOP*/}
"=" { return EQUALS; /*if there is a = found in the program then it is assigned the token EQUALS*/ }
";" { return SEMICOLON; /* if the a ; is found in the progran then it is assigned the token SEMICOLON*/}
"," { return COMMA; /* if there is a , found in the program then it is assigned the token COMMA*/}

[ \t\n\r]+ {/*skipping white space */}

[0-9]+ {
	yylval.ival = strtol(yytext, 0, 10); /*If there is a number found in the program that is not in double quotes its assigned NUMBER*/
	return NUMBER;
}

[a-zA-Z_][a-zA-Z0-9_]* {
	yylval.str = strdup(yytext); /* If there is a string input and it does not fall into any of the tokens above, it is assigned an ID*/
	return ID;
}

\"[^\"]*\" { 
	yylval.str = strdup(yytext); /* If the scanner finds a set of double quotes with characters or empty in between, it is assigned a STRING*/
	return STRING;
}

%%


