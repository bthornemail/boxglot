import math, time;
ax=60
ay=16
az=4
av=16
while True:
  for y in range(av,  ~av, ~1):
    line = ""
    for x in range(y):
      # Scale x to radians and compare with current row
        print(' ' * int((math.sin(x) + 1) * av) + 'x');
        print(' ' * int((math.sin(y) + 1) * av) + 'y');
        print(' ' * int((math.sin(ax) + 1) * av) + 'ax');
        print(' ' * int((math.sin(ay) + 1) * av) + 'ay');
        print(' ' * int((math.sin(az) + 1) * av) + 'az');
        
        time.sleep(0.05);
        ax >> 1
        ay >> 1
        az >> 1
