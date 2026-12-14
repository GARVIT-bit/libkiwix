// Runs the real kiwix::canStoreLargeFiles() on directories and reports details.
#include "tools.h"
#include <chrono>
#include <cerrno>
#include <cstdio>
#include <cstring>
#include <string>
#include <fcntl.h>
#include <unistd.h>
#include <sys/vfs.h>
int main(int argc, char** argv)
{
  // usage: probe <dir> <expected: true|false>
  const std::string dir = argv[1];
  struct statfs fs{};
  statfs(dir.c_str(), &fs);
  const std::string raw = dir + "/raw_probe";
  const int fd = open(raw.c_str(), O_RDWR | O_CREAT, 0600);
  errno = 0;
  const int r = fd < 0 ? -1 : ftruncate(fd, off_t(1) << 32);
  const int e = errno;
  if (fd >= 0) { close(fd); unlink(raw.c_str()); }
  // Same, but unlinked before being extended.
  const int fd2 = open(raw.c_str(), O_RDWR | O_CREAT, 0600);
  if (fd2 >= 0) {
    unlink(raw.c_str());
    errno = 0;
    const int r2 = ftruncate(fd2, off_t(1) << 32);
    printf("     unlink first: ftruncate=%d (%s)\n", r2, errno ? strerror(errno) : "no error");
    close(fd2);
  }
  const auto t = std::chrono::steady_clock::now();
  const bool got = kiwix::canStoreLargeFiles(dir);
  const double ms = std::chrono::duration<double, std::milli>(std::chrono::steady_clock::now() - t).count();
  // "undeletable": files can be created but not removed, so true is expected.
  const std::string want = argv[2];
  const bool ok = fd >= 0 && (want == "true" ? got && r == 0
                              : want == "false" ? !got && e == EFBIG
                              : got);
  printf("%s %zu-bit dir=%s fs=0x%lx free=%lluMiB raw_open=%s raw_ftruncate=%d (%s) canStoreLargeFiles=%s in %.1f ms\n",
         ok ? "PASS" : "FAIL", sizeof(void*) * 8, dir.c_str(), (unsigned long)fs.f_type,
         (unsigned long long)fs.f_bavail * fs.f_bsize >> 20, fd < 0 ? "failed" : "ok", r,
         e ? strerror(e) : "no error", got ? "true" : "false", ms);
  return ok ? 0 : 1;
}
