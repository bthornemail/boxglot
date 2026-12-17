To bridge a Linux UART device (/dev/tty*) with a TCP/IP network (often called Serial-over-TCP or a UART-to-TCP bridge), use socat or ser2net depending on whether you want a quick command-line bridge or a persistent background service.

1. Quick Bridge Using socat (Recommended for Testing)

socat is the most flexible command-line tool for piping data bidirectionally between a serial device node and a TCP socket.
• Expose a local UART as a TCP server. Listen on TCP port 5000 and forward all traffic to /dev/ttyUSB0 at 115200 baud:bash
socat TCP-LISTEN:5000,fork,reuseaddr FILE:/dev/ttyUSB0,b115200,raw,echo=0
Use code with caution.
• Connect a local UART to a remote TCP server. Act as a TCP client connecting to 192.168.1.50:5000:bash
socat TCP:192.168.1.50:5000 FILE:/dev/ttyS0,b9600,raw,echo=0
Use code with caution.
• Create a virtual UART (PTY) connected to a remote TCP port. Useful if an application expects a local /dev/tty* file, but the physical device is across the network (also noted by users on Reddit): [1] (https://www.reddit.com/r/embedded/comments/14kvp99/how_to_simulate_an_uart_in_the_host_linux_computer/)
bash
socat PTY,link=/dev/ttyV0,raw,echo=0 TCP:192.168.1.50:5000
Use code with caution.

2. Persistent Daemon Using ser2net (Best for Production)

If you need a reliable, multi-port serial-to-network proxy that starts automatically at boot, install ser2net (sudo apt install ser2net).
Configure /etc/ser2net.yaml to map a TCP port directly to your device:
yaml
connection: &uart1
  accepter: tcp,5000
  enable: on
  options:
    kickolduser: true
  connector: serialdev,/dev/ttyUSB0,115200n81,local
Use code with caution.
Restart the service with sudo systemctl restart ser2net.

3. Minimalist Alternative (nc / Netcat)

If you are on a stripped-down embedded Linux system without socat or ser2net, configure the port first using stty and pipe it through nc: [1] (https://stackoverflow.com/questions/484740/converting-serial-port-data-to-tcp-ip-in-a-linux-environment)
bash
stty -F /dev/ttyS0 115200 raw -echo
nc -l -p 5000 < /dev/ttyS0 > /dev/ttyS0
Use code with caution.
(Note: Basic nc setups typically drop after a single client disconnects, unlike socat with fork or ser2net.)

4. Running Full TCP/IP Over UART (PPP / SLIP)

If your goal is not raw byte forwarding, but rather running a real IP network interface (ppp0 or sl0) between two Linux boards over TX/RX pins, use PPPD (pppd) or SLIP (slattach) instead of raw socket bridges: [1] (https://unix.stackexchange.com/questions/478683/uart-to-uart-tcp-ip-connection)
bash
# Example using slattach for Serial Line IP (SLIP)
sudo slattach -p slip -s 115200 /dev/ttyAMA0 &
sudo ifconfig sl0 192.168.10.1 pointopoint 192.168.10.2 up
Use code with caution.
To give you an exact configuration or code snippet, let me know:
• Direction (exposing a local UART to the network, or connecting a local app to a remote TCP-serial server)
• Use case (quick CLI command, systemd service, custom C/Python socket code, or full IP networking over serial)
• Serial parameters (device path like /dev/ttyUSB0 or /dev/ttyAMA0, and baud rate)
