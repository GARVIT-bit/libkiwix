# A pass-through filesystem whose truncate takes 3 s, like a driver writing zeros.
import errno, os, sys, time
from fuse import FUSE, FuseOSError, Operations

class Slow(Operations):
    def __init__(self, root): self.root = root
    def _p(self, path): return os.path.join(self.root, path.lstrip('/'))
    def getattr(self, path, fh=None):
        try: st = os.lstat(self._p(path))
        except OSError as e: raise FuseOSError(e.errno)
        return {k: getattr(st, k) for k in ('st_mode', 'st_nlink', 'st_size', 'st_uid', 'st_gid', 'st_atime', 'st_mtime', 'st_ctime')}
    def readdir(self, path, fh): return ['.', '..'] + os.listdir(self._p(path))
    def statfs(self, path):
        s = os.statvfs(self._p(path))
        return {k: getattr(s, k) for k in ('f_bsize', 'f_frsize', 'f_blocks', 'f_bfree', 'f_bavail', 'f_files', 'f_ffree', 'f_namemax')}
    def create(self, path, mode, fi=None): return os.open(self._p(path), os.O_RDWR | os.O_CREAT | os.O_EXCL, mode)
    def open(self, path, flags): return os.open(self._p(path), flags)
    def read(self, path, size, offset, fh): return os.pread(fh, size, offset)
    def write(self, path, data, offset, fh): return os.pwrite(fh, data, offset)
    def truncate(self, path, length, fh=None):
        time.sleep(3)
        os.truncate(self._p(path), length)
    def unlink(self, path): os.unlink(self._p(path))
    def mkdir(self, path, mode): os.mkdir(self._p(path), mode)
    def release(self, path, fh): os.close(fh)
    def flush(self, path, fh): return 0
    def chmod(self, path, mode): os.chmod(self._p(path), mode)
    def utimens(self, path, times=None): os.utime(self._p(path), times)

FUSE(Slow(sys.argv[1]), sys.argv[2], foreground=True, nothreads=False)
