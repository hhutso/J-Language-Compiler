global int x;
global int y;

function myfunc()
{
	call printf("in myfunc,");
	call printf(" but cannot use args yet!\n");
	x = 42;
}

program {
	call myfunc("This", "is a test", 3);
	call printf("The expression 392+48+712 evaluates to: ");
	call printf("%d", 392+48+712);
	call printf("\nVariable x is: ");
	call printf("%d", x);
	call printf("\n");
}
