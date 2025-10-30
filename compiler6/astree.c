/****
Name: Hailey Hudson
Date: 05/02/2025
CS 370
Compiler 6
astree.c

Created by Dr. Cook, modified by me
 ****/

#include <stdlib.h>
#include <stdio.h>
#include <string.h>
#include "astree.h"

char* instr;
int hval = 0;

char* regstr;
int varOffset;

void genDataSection(FILE* out, char** strings, int index);
static int getUniqueLabelID();

int debug1 = 0;
int debug2 = 0;


ASTNode* newASTNode(ASTNodeType type)
{
	int i;
	ASTNode* node = (ASTNode*) malloc(sizeof(ASTNode));
	if (node == NULL)
		return NULL;
	node->type = type;
	node->valType = T_INT;
	node->varKind = K_GLOBAL;
	node->ival = 0;
	node->strval = 0;
	node->strNeedsFreed = 0;
	node->next = 0;
	for (i = 0; i < ASTNUMCHILDREN; i++)
		node->child[i] = 0;
	return node;
}

#define INDENTAMT 3
static char* levelPrefix(int level)
{
	static char prefix[128];
	int i;
	for (i = 0; i < level*INDENTAMT && i < 126; i++)
		prefix[i] = ' ';
	prefix[i] = '\0';
	return prefix;
}

void freeASTree(ASTNode* node)
{
	if (!node)
		return;
	freeASTree(node->child[0]);
	freeASTree(node->child[1]);
	freeASTree(node->child[2]);
	freeASTree(node->next);
	if (node->strNeedsFreed && node->strval)
		free(node->strval);
	free(node);
}

void printASTree(ASTNode* node, int level, FILE *out)
{
	if (!node){
		return;
	}
	fprintf(out, "%s", levelPrefix(level));
	switch(node->type) {
		case AST_PROGRAM:
			fprintf(out, "Whole Program AST: \n");
			fprintf(out, "%s--globalvars--\n", levelPrefix(level + 1));
			printASTree(node->child[0], level + 1, out);
			fprintf(out, "%s--functions--\n", levelPrefix(level + 1));
			printASTree(node->child[1], level + 1, out);
			fprintf(out, "%s--program--\n", levelPrefix(level + 1));
			printASTree(node->child[2], level + 1, out);
			break;
		case AST_VARDECL:
			fprintf(out, "Variable declaration (%s)", node->strval);
			if (node->valType == T_INT)
				if (node->varKind != K_GLOBALARRAY)
				       fprintf(out, " type int\n");
				else
					fprintf(out, " type int array size %d\n", node->ival);
			else if(node->valType == T_LONG)
				fprintf(out, " type long\n");
			else if (node->valType == T_STRING)
				fprintf(out, " type string\n");
			else 
				fprintf(out, " type unknown (%d)\n", node->valType);
			break;
		case AST_FUNCTION:
			fprintf(out, "Function def (%s)\n", node->strval);
			fprintf(out, "%s--params--\n", levelPrefix(level + 1));
			printASTree(node->child[0], level + 1, out);
			fprintf(out, "%s--locals--\n", levelPrefix(level + 1));
			printASTree(node->child[2], level + 1, out);
			fprintf(out, "%s--body--\n", levelPrefix(level + 1));
			printASTree(node->child[1], level + 1, out);
			break;
		case AST_SBLOCK:
			fprintf(out, "Statement block\n");
			printASTree(node->child[0], level + 1, out);
			break;
		case AST_FUNCALL:
			fprintf(out, "Function call (%s)\n", node->strval);
			printASTree(node->child[0], level + 1, out);
			break;
		case AST_ARGUMENT:
			fprintf(out, "Funcall argument\n");
			printASTree(node->child[0], level + 1, out);
			break;
		case AST_ASSIGNMENT:
			fprintf(out, "Assignment to (%s) ", node->strval);
			if (node->varKind == K_GLOBALARRAY) {
				fprintf(out, "array var\n");
				fprintf(out, "%s--index--\n", levelPrefix(level + 1));
				printASTree(node->child[0], level + 1, out);
			}
			else
				fprintf(out, "simple var\n");
			fprintf(out, "%s--right hand side--\n", levelPrefix(level + 1));
			printASTree(node->child[0], level + 1, out);
			break;
		case AST_WHILE:
			fprintf(out, "While loop\n");
			printASTree(node->child[0], level + 1, out);
			fprintf(out, "%s--body--\n", levelPrefix(level + 1));
			printASTree(node->child[1], level + 1, out);
			break;
		case AST_IFTHEN:
			fprintf(out, "If then\n");
			printASTree(node->child[0], level + 1, out);
			fprintf(out, "%s--ifpart--\n", levelPrefix(level + 1));
			printASTree(node->child[1], level + 1, out);
			fprintf(out, "%s--elsepart--\n", levelPrefix(level + 1));
			printASTree(node->child[2], level + 1, out);
			break;
		case AST_EXPRESSION:
			fprintf(out, "Expression (op %d, %c)\n", node->ival, node->ival);
			printASTree(node->child[0], level + 1, out);
			printASTree(node->child[1], level + 1, out);
			break;
		case AST_RELEXPR:
			fprintf(out, "Relational Expression(op %d, %c)\n", node->ival, node->ival);
			printASTree(node->child[0], level + 1, out);
			printASTree(node->child[1], level + 1, out);
			break;
		case AST_VARREF:
			fprintf(out, "Variable ref (%s)", node->strval);
			if (node->varKind == K_GLOBALARRAY) {
				fprintf(out, " array ref\n");
				printASTree(node->child[0], level + 1, out);
			} else
				fprintf(out, "\n");
			break;
		case AST_CONSTANT:
			if (node->valType == T_INT)
				fprintf(out, "Int Constant = %d\n", node->ival);
			else if (node->valType == T_STRING)
				fprintf(out, "String Constant = (%s)\n", node->strval);
			else if (node->valType == T_RETURNVAL) //New
				fprintf(out, "Return Value\n");
			else
				fprintf(out, "Unknown Constant\n");
			break;
		default:
			fprintf(out, "Unknown AST node!\n");
		}
	printASTree(node->next, level, out);
}

void genCodeFromASTree(ASTNode* node, int count, FILE *out)
{
	if (!node)
		return;
	switch(node->type){
		case AST_PROGRAM:
			if (debug1) fprintf(out, "#\n# Program Node\n#\n\n");
				genCodeFromASTree(node->child[0], count, out);
			fprintf(out, "#\n# Functions\n#\n");
				genCodeFromASTree(node->child[1], count, out);
			fprintf(out, "#\n# Code Section\n#\n");
			fprintf(out, "\t.text\n\t.globl  main\nmain:\n");
			fprintf(out, "\tpushq\t%%rbp\n");
			fprintf(out, "\tmovq\t%%rsp, %%rbp\n\tsubq\t$16, %%rsp\n");
				genCodeFromASTree(node->child[2], count, out);
			fprintf(out, "\tmovl\t$0, %%eax\n");
			fprintf(out, "\tleave\n\tret\n");
			fprintf(out, "\t.section\t.note.GNU-stack,\"\", @progbits\n\n");
			
			//For read int function
			fprintf(out,"#\n# Library function readInt()\n#\n");
       			fprintf(out, "\t.section\t.rodata\n.LC0:\t.string\t \"%%d\"\n");
       			fprintf(out, "\t.text\n\t.globl\treadInt\n\t.type\treadInt, @function\n");
       			fprintf(out, "\treadInt:\npushq\t%%rbp\n\tmovq\t%%rsp, %%rbp\n");
       			fprintf(out, "\tsubq\t$16, %%rsp\n\tleaq\t-12(%%rbp), %%rsi\n");
       			fprintf(out, "\tleaq\t.LC0(%%rip), %%rdi\n\tmovl\t$0, %%eax\n");
       			fprintf(out, "\tcall\tscanf@PLT\n\tmovl\t-12(%%rbp), %%eax\n\tleave\n\tret\n\n");
       			
       			if (debug2) fprintf(out, "#\n# End Program Node\n #\n");
			break;
		case AST_VARDECL:
			if (debug1) fprintf(out, "# VARDECL Node for %s\n", node->strval);
			if  ((node->valType == T_INT) && (node->varKind != K_GLOBALARRAY) && (node->varKind == K_GLOBAL)) {
				fprintf(out, "\t.comm\t%s, 4, 4\n", node->strval);
				break;
			}
			else if ((node->valType == T_STRING) && (node->varKind == K_GLOBAL)) {
				fprintf(out, ".SC%d:\t.string\t %s\n", node->ival, node->strval );
				break;
			}
			else if (node->varKind == K_GLOBALARRAY) {
				fprintf(out, "\t.comm\t%s, %d, 32\n", node->strval, node->ival);
				break;
			}
			else if (node->varKind == K_LOCAL){
				fprintf(out, "\tmovl\t%%eax, -%d(%%rbp)\n", node->ival);
				break;
			}
			varOffset = node->ival;
			 if (node->varKind = K_PARAM && varOffset >= 16){
				fprintf(out, "#param decl\n");
				switch(varOffset){
					case 16 : regstr = "%rdi"; break;
					case 24 : regstr = "%rsi"; break;
					case 32 : regstr = "%rdx"; break;
					case 40 : regstr = "%rcx"; break;
				}
				fprintf(out, "\tmovq\t%s, -%d(%%rbp)\n", regstr, varOffset);
			}
			if (debug2) fprintf(out, "# end VARDECL Node\n\n");
			break;
		case AST_FUNCTION:
			if (debug1) fprintf(out, "# FUNCTION Node for %s\n", node->strval);
			fprintf(out, "\t.text\n\t.globl\t%s\n%s:\n\tpushq\t%%rbp\n\tmovq\t%%rsp, %%rbp\n\tsubq\t$128, %%rsp\n", node->strval, node->strval);
				genCodeFromASTree(node->child[0], count, out);
				genCodeFromASTree(node->child[2], count, out);
				genCodeFromASTree(node->child[1], count, out);
			fprintf(out, "\tmovq\t-8(%%rbp), %rbx\n");
			fprintf(out, "\tmovl\t$0, %%eax\n\tleave\n\tret\n\n");
			if (debug2) fprintf(out, "# end FUNCTION Node\n\n");
			break;
		case AST_SBLOCK:
			//NOT UTILIZED
			break;
		case AST_FUNCALL:
			if (debug1) fprintf(out, "# FUNCALL Node to %s\n", node->strval);
			genCodeFromASTree(node->child[0], count, out);
			fprintf(out, "\tcall\t%s@PLT\n\tmovq\t%%rax, %%rdx\n", node->strval);
			if (debug2) fprintf(out, "# end FUNCALL Node\n\n");
			break;
		case AST_ARGUMENT:
			if (debug1) fprintf(out, "# ARG Node\n");
			genCodeFromASTree(node->child[0], count, out);
			if (node->child[0]->valType == T_INT){
				fprintf(out, "\tmovq\t%%rax, %s\n", node->strval);
			}
			if (debug2) fprintf(out, "# end ARG Node\n\n");
			break;
		case AST_ASSIGNMENT:
			if (debug1) fprintf(out, "# ASSIGNMENT Node for %s\n", node->strval);
			genCodeFromASTree(node->child[0], count, out);
			if (node->varKind == K_GLOBAL){
				fprintf(out, "\tmovl\t%%eax, %s(%%rip)\n", node->strval);
			}
			else if ((node->varKind == K_PARAM)||(node->varKind == K_LOCAL)){
				fprintf(out, "\tmovl\t%%eax, -%d(%%rbp)\n", node->ival);
			}
			else if (node->varKind == K_GLOBALARRAY){
				fprintf(out, "\tpushq\t%%rax\n");
				genCodeFromASTree(node->child[1], count, out);
				fprintf(out, "\tcltq\n\tleaq\t%s(%%rip), %%rdx\n", node->strval);
				fprintf(out, "\tpopq\t%%rcx\n");
				fprintf(out, "\tmovl\t%%ecx, (%%rdx, %%rax, 4)\n");
			}
			if (debug2) fprintf(out, "# end ASSIGNMENT Node\n\n");
			break;
		case AST_WHILE:
			if (debug1) fprintf(out, "# WHILE Node\n");
			count = getUniqueLabelID();
			int count3 = getUniqueLabelID();
			fprintf(out, "\tjmp\tLL%d\n", count3);
			fprintf(out,"LL%d:\n", count);
				genCodeFromASTree(node->child[1], count, out);
			fprintf(out, "LL%d:\n", count3);
				genCodeFromASTree(node->child[0], count, out);
			if (debug2) fprintf(out, "# end WHILE Node\n\n");
			break;
		case AST_IFTHEN:
			if (debug1) fprintf(out, "# IFTHEN Node\n");
			count = getUniqueLabelID();
			genCodeFromASTree(node->child[0], count, out);

			genCodeFromASTree(node->child[2], count, out);
			int count2 = getUniqueLabelID();
				fprintf(out, "\tjmp\tLL%d\n", count2);
				fprintf(out, "LL%d:\n", count);
			genCodeFromASTree(node->child[1], count, out);
				fprintf(out, "LL%d:\n", count2);
			if (debug2) fprintf(out, " # end IFTHEN Node\n\n");
			break;
		case AST_EXPRESSION:
			if (debug1) fprintf(out, "# EXPRESSION Node\n");
			genCodeFromASTree(node->child[0], count, out);
				fprintf(out, "\tpushq\t%%rax\n");
			genCodeFromASTree(node->child[1], count, out);
				fprintf(out, "\tpopq\t%%rcx\n");
			if (node->ival == '+'){
				fprintf(out, "\taddl\t%%ecx, %%eax\n");
			}
			else if (node->ival == '-'){
				fprintf(out, "\tsubl\t%%eax, %%ecx\n\tmovl\t%%ecx, %%eax\n");
			}
			if (debug2) fprintf(out, "# end EXPRESSION Node\n\n");
			break;
		case AST_RELEXPR:
			if (debug1) fprintf(out, "# RELOP EXPRESSION Node\n");
			genCodeFromASTree(node->child[0], count, out);
				fprintf(out, "\tpushq\t%%rax\n");
			genCodeFromASTree(node->child[1], count, out);
				fprintf(out, "\tpopq\t%%rcx\n");
				fprintf(out, "\tcmpl\t%%eax, %%ecx\n");
			switch(node->ival){
				case '<' : instr = "jl"; break;
				case '>' : instr = "jg"; break;
				case '!' : instr = "jne"; break;
				case '=' : instr = "je"; break;
				default: instr = "unknown relop";
			}
			fprintf(out, "\t%s\tLL%d\n", instr, count);
			if (debug2) fprintf(out, "# end RELOP EXPRESSION Node\n\n");
			break;
		case AST_VARREF:
			if (debug1) fprintf(out, "# VARREF Node for %s\n", node->strval);
			if (node->valType == T_STRING){
				break;
			}
			else if (node->varKind == K_GLOBAL){
				fprintf(out, "\tmovl\t%s(%%rip), %%eax\n", node->strval);
			}
			else if ((node->varKind == K_LOCAL)||(node->varKind == K_PARAM)){
				fprintf(out, "\tmovl\t-%d(%%rbp), %%eax\n", node->ival);
			}
			else if (node->varKind == K_GLOBALARRAY) {
				genCodeFromASTree(node->child[0], count, out);
				fprintf(out, "\tcltq\n\tleaq\t%s(%%rip), %%rdx\n", node->strval);
				fprintf(out, "\tmovl\t(%%rdx, %%rax, 4), %%eax\n");
			}
			if (debug2) fprintf(out, "# end VARREF Node\n\n");
			break;
		case AST_CONSTANT:
			if (debug1) fprintf(out, "# CONSTANT Node\n");
			if (node->valType == T_INT) {
				fprintf(out, "\tmovl\t$%d, %%eax\n", node->ival);
			}
			else if (node->valType == T_STRING) {
				fprintf(out, "\tleaq\t.SC%d(%%rip), %%rax\n\tmovq\t%%rax, %%rdi\n", node->ival);
			}
			else if (node->valType == T_RETURNVAL) {
				fprintf(out, "\tmovq\t%%rdx, %%rax\n");
			}
			break;
			if (debug2) fprintf(out, "# end CONSTANT Node\n\n");
		default:
			fprintf(out, "");
		}
	
	genCodeFromASTree(node->next, count, out);
			
	
}

void genDataSection(FILE* out, char** strings, int index){

	fprintf(out, "\n\t.data\n");
	for(int i = 0; i < index; i++){
		fprintf(out, ".SC%d:\t.string\t %s\n", i, strings[i]);
	}
}

static int getUniqueLabelID(){
	return hval++;
}
