"""Tiny in-process SFTP server (paramiko) so the lab's SFTP path can be tested without Docker/OpenSSH.
For a realistic server use docker-compose.yml (atmoz/sftp) instead."""
import os, socket, threading, paramiko
from paramiko import SFTPServer, SFTPServerInterface, SFTPAttributes, SFTPHandle, SFTP_OK

ROOT = None
class _Srv(paramiko.ServerInterface):
    def check_auth_password(self, u, p):
        return paramiko.AUTH_SUCCESSFUL if (u, p) == ("partner", "secret") else paramiko.AUTH_FAILED
    def get_allowed_auths(self, u): return "password"
    def check_channel_request(self, kind, cid): return paramiko.OPEN_SUCCEEDED
class _SFTP(SFTPServerInterface):
    def _p(self, path): return os.path.join(ROOT, path.lstrip("/"))
    def list_folder(self, path):
        out = []
        for n in os.listdir(self._p(path)):
            a = SFTPAttributes.from_stat(os.stat(os.path.join(self._p(path), n))); a.filename = n; out.append(a)
        return out
    def stat(self, path): return SFTPAttributes.from_stat(os.stat(self._p(path)))
    lstat = stat
    def open(self, path, flags, attr):
        h = SFTPHandle(flags); h.filename = self._p(path); h.readfile = open(h.filename, "rb"); return h

def start(root, port=2222):
    global ROOT; ROOT = root
    key = paramiko.RSAKey.generate(2048)
    sock = socket.socket(); sock.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    sock.bind(("127.0.0.1", port)); sock.listen(5)
    def serve():
        while True:
            try: c, _ = sock.accept()
            except OSError: return
            t = paramiko.Transport(c); t.add_server_key(key)
            t.set_subsystem_handler("sftp", SFTPServer, _SFTP); t.start_server(server=_Srv())
    threading.Thread(target=serve, daemon=True).start()
    return sock

if __name__ == "__main__":
    import sys, time; start(sys.argv[1]); print("SFTP up on 2222"); time.sleep(3600)
