#include <stdio.h>

int main(void)
{
   char buf[4096];
   int x;
   
   while (fgets(buf, sizeof(buf)-2, stdin) != NULL) {
        for (x = 0; x < 128; ) {
            printf("0x%c%c, ", buf[x], buf[x+1]);
            if (!((x += 2) & 31)) printf("\n");
        }
   }
}


/* ref:         HEAD, origin/pr/13 */
/* git commit:  54a1e0aa02dc19304b511a121fe991b398064f4f */
/* commit time: 2026-05-03 23:04:29 +0800 */
