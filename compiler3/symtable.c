/****
Name: Hailey Hudson
Date: 03/20/2025
CS 370
Compiler 3
symtable.c

Created by Dr. Cook, modified by me
****/

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "symtable.h"

#define TABLESIZE 97

//Table Hash Function

static int hash(char *str)
{
	int h = 0;
	int i;
	for (i = 0; i < strlen(str); i++)
		h += str[i];
	h = h % TABLESIZE;
	return h;
}

//Create a new Symbol Table and return pointer to it
Symbol** newSymbolTable()
{
	int i;
	Symbol** table;
	table = (Symbol**) malloc(sizeof(Symbol*)*TABLESIZE);
	for (i = 0; i < TABLESIZE; i++)
		table[i] = 0;
	return table;
}

//Add a new Symbol to the given symbol table
int addSymbol(Symbol** table, char* name, ScopeLevel scopeLevel, DataType type, unsigned int size, int offset, SymbolKind kind)
{
	if (!table) {
		fprintf(stderr, "Error: Symble table is NULL\n");
		return (-1);
	}
	int index = hash(name);
	Symbol* newSymbol = (Symbol*)malloc(sizeof(Symbol));
	if (!newSymbol){ return -1; fprintf(stderr, "malloc failed in addSymbol\n");} //if malloc fails
	
	newSymbol->name = strdup(name);
	if (!newSymbol->name){
		free(newSymbol);
		return -1;
	}

	newSymbol->scopeLevel = scopeLevel;
	newSymbol->type = type;
	newSymbol->size = size;
	newSymbol->offset = offset;
	newSymbol->kind = kind;

	newSymbol->next = table[index];
	table[index] = newSymbol;

	return 0;
}

//Lookup a symbol name to see if its in symbol table
Symbol* findSymbol(Symbol** table, char* name)
{
	if (!table || !name) {
		fprintf(stderr, "Error: Symble table is NULL\n");
		return NULL;
	}
	int index = hash(name);
	Symbol* current = table[index];

	while(current){
		if (!current->name || !name){ fprintf(stderr, "name failed in find symbol\n"); return NULL;}
		if (strcmp(current->name, name) == 0) {
			return current;
		}
		current = current->next;
	}
	return NULL;
}

//Iterator over entire symbol table
Symbol* iterSymbolTable(Symbol** table, SymbolTableIter* iter)
{
	Symbol* cur;
	if (iter->index == -1) {
		//start at index 0
		iter->index = 0;
		cur = table[iter->index];
	} else {
		//start where we left off
		cur = iter->lastsym->next;
	}

	//if we have another symbol already, use it (loop will be skipped)
	//otherwise, search for next index that has symbols (is not empty)
	while (!cur && iter->index < TABLESIZE - 1) {
		iter->index++;
		cur = table[iter->index];
	}
	iter->lastsym = cur;
	return cur;
}

//Walk the table and the lists and free all symbol names and symbol structs
void freeAllSymbols(Symbol** table)
{
	int i;
	Symbol *cur, *stmp;
	for (i = 0; i < TABLESIZE; i++) {
		cur = table[i];
		while (cur) {
			stmp = cur;
			cur = cur->next;
			stmp->next = 0; //safety
			free(stmp->name);
			stmp->name = 0; //safety
			free(stmp);
		}
		table[i] = 0;
	}
}

//Deletes all symbols that are at a given scope level and above
int delScopeLevel(Symbol** table, ScopeLevel scopeLevel)
{
	int i;
	Symbol *prev = 0, *cur = 0, *t;
	for (i = 0; i < TABLESIZE; i++) {
		prev = 0;
		cur = table[i];
		while (cur) {
			if (cur->scopeLevel >= scopeLevel) {
				t = cur;
				if (prev)
					prev->next = cur->next;
				else
					table[i] = cur->next;
				cur = cur->next;
				free(t->name);
				t->name = 0; //safety
				t->next = 0; //safety
				free(t);
			} else {
				prev = cur;
				cur = cur->next;
			}
		}
	}
	return 0;

}
