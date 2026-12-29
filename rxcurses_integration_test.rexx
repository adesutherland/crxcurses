/* Verify that SAY reaches stdscr even without a physical terminal. */
options levelb
import rxcurses

screen = initscr()
if screen = 0 then exit 1
call redirectsay
say "SAY redirected"
y = 0
x = 0
call getyx screen, y, x
if y = 0 & x = 0 then exit 1
return 0
