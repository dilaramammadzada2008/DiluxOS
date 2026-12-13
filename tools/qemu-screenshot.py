import socket, sys, time
# QEMU monitor-dan ekran şəkli: python3 shot.py /tmp/s.ppm
s = socket.socket(socket.AF_UNIX)
s.connect('/tmp/qm.sock')
time.sleep(0.3)
s.recv(4096)
s.send(('screendump ' + sys.argv[1] + '\n').encode())
time.sleep(1.5)
s.close()
