/****
Name: Hailey Hudson
Date: 04/03/2025
CS 370
Compiler 4
astree.h

Created by Dr. Cook 
 ****/

#ifndef ASTREE_H
#define ASTREE_H

#include "symtable.h"

typedef enum {
	AST_PROGRAM, AST_VARDECL, AST_FUNCTION, AST_SBLOCK, AST_FUNCALL, AST_ASSIGNMENT, AST_WHILE, AST_IFTHEN, AST_EXPRESSION, AST_VARREF, AST_CONSTANT, AST_ARGUMENT, AST_RELEXPR
} ASTNodeType;

#define ASTNUMCHILDREN 3

typedef struct astnode_s {
	ASTNodeType type;
	DataType valType;
	SymbolKind varKind;
	int ival;
	char* strval;
	int strNeedsFreed;
	struct astnode_s* next;
	struct astnode_s* child[ASTNUMCHILDREN];
} ASTNode;

ASTNode* newASTNode(ASTNodeType type);
void freeASTree(ASTNode* tree);
void printASTree(ASTNode* tree, int level, FILE *out);
void genCodeFromASTree(ASTNode* tree, int count, FILE *out);

#endif
