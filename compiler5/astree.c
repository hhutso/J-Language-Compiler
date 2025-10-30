/****
Name: Hailey Hudson
Date: 04/18/2025
CS 370
Compiler 5
astree.c

Created by Dr. Cook, modified by me
 ****/

#include <stdlib.h>
#include <stdio.h>
#include <string.h>
#include "astree.h"

char* instr;
int hval = 0;

void genDataSection(FILE* out, char** strings, int index);
static int getUniqueLabelID();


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
			break;
		case AST_VARDECL:
			if (node->valType == T_INT) {
				fprintf(out,"\t.comm\t%s, 4, 4\n", node->strval);
			}
			if (node->valType == T_STRING) {
				fprintf(out, ".SC%d:\t.string\t %s\n", node->ival, node->strval );
			}
			break;
		case AST_FUNCTION:
			fprintf(out, "\t.text\n\t.globl\t%s\n%s:\n\tpushq\t%%rbp\n\tmovq\t%%rsp, %%rbp\n\tsubq\t$96, %%rsp\n", node->strval, node->strval);
			fprintf(out, "\tmovq\t%%rbx, -8(%%rbp)\n\tmovq\t%%rdi, -16(%%rbp)\n\tmovq\t%%rsi, -24(%%rbp)\n\tmovq\t%%rdx, -32(%%rbp)\n");
				genCodeFromASTree(node->child[1], count, out);
			fprintf(out, "\tmovq\t-8(%%rbp), %rbx\n");
			fprintf(out, "\tmovl\t$0, %%eax\n\tleave\n\tret\n\n");
			break;
		case AST_SBLOCK:
			//NOT UTILIZED
			break;
		case AST_FUNCALL:
			genCodeFromASTree(node->child[0], count, out);
			fprintf(out, "\tcall\t%s@PLT\n", node->strval);
			break;
		case AST_ARGUMENT:
			genCodeFromASTree(node->child[0], count, out);
			if (node->child[0]->valType == T_INT){
				fprintf(out, "\tmovq\t%%rax, %s\n", node->strval);
			} else if ( node->child[0]->valType == T_STRING) {
				fprintf(out, " %s\n", node->strval);
			}
			break;
		case AST_ASSIGNMENT:
			genCodeFromASTree(node->child[0], count, out);
			fprintf(out, "\tmovl\t%%eax, %s(%%rip)\n", node->strval);
			break;
		case AST_WHILE:
			count = getUniqueLabelID();
			int count3 = getUniqueLabelID();
			fprintf(out, "\tjmp\tLL%d\n", count3);
			fprintf(out,"LL%d:\n", count);
				genCodeFromASTree(node->child[1], count, out);
			fprintf(out, "LL%d:\n", count3);
				genCodeFromASTree(node->child[0], count, out);
			break;
		case AST_IFTHEN:
			count = getUniqueLabelID();
			genCodeFromASTree(node->child[0], count, out);

			genCodeFromASTree(node->child[2], count, out);
			int count2 = getUniqueLabelID();
				fprintf(out, "\tjmp\tLL%d\n", count2);
				fprintf(out, "LL%d:\n", count);
			genCodeFromASTree(node->child[1], count, out);
				fprintf(out, "LL%d:\n", count2);
			break;
		case AST_EXPRESSION:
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
			break;
		case AST_RELEXPR:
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
			break;
		case AST_VARREF:
			fprintf(out, "\tmovl\t%s(%%rip), %%eax\n", node->strval);
			break;
		case AST_CONSTANT:
			if (node->valType == T_INT) {
				fprintf(out, "\tmovl\t$%d, %%eax\n", node->ival);
			}
			if (node->valType == T_STRING) {
				fprintf(out, "\tleaq\t.SC%d(%%rip),", node->ival);
			}
			break;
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
