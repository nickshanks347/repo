/*
 * Skeuse Taptic Vibe - adds or removes a dylib in a LaunchDaemon plist's
 * EnvironmentVariables.DYLD_INSERT_LIBRARIES (binary or XML plist).
 *
 * Copyright (C) 2026  Nick
 *
 * This program is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation, either version 2 of the License, or
 * (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program.  If not, see <https://www.gnu.org/licenses/>.
 *
 * usage: skeuse_vibe_plist add|remove PLIST DYLIB
 * Writes the plist back in binary format, atomically (temp file + rename).
 */
#include <CoreFoundation/CoreFoundation.h>
#include <fcntl.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>

static void err(const char *s) {
    size_t n = strlen(s);
    if (write(2, s, n) < 0) { /* ignore */ }
}

static char *path_list_get(CFDictionaryRef env) {
    CFStringRef cur = (CFStringRef)CFDictionaryGetValue(env, CFSTR("DYLD_INSERT_LIBRARIES"));
    if (!cur || CFGetTypeID(cur) != CFStringGetTypeID()) return 0;
    CFIndex len = CFStringGetLength(cur);
    if (len == 0) return 0;
    const char *p = CFStringGetCStringPtr(cur, kCFStringEncodingUTF8);
    if (p) return strdup(p);
    CFIndex max = CFStringGetMaximumSizeForEncoding(len, kCFStringEncodingUTF8) + 1;
    char *buf = (char *)malloc((size_t)max);
    if (!buf) return 0;
    if (!CFStringGetCString(cur, buf, max, kCFStringEncodingUTF8)) { free(buf); return 0; }
    return buf;
}

static int in_list(const char *list, const char *item) {
    size_t ilen = strlen(item);
    const char *p = list;
    while (p && *p) {
        const char *e = strchr(p, ':');
        size_t n = e ? (size_t)(e - p) : strlen(p);
        if (n == ilen && strncmp(p, item, n) == 0) return 1;
        p = e ? e + 1 : 0;
    }
    return 0;
}

static void set_list(CFMutableDictionaryRef env, const char *value) {
    CFStringRef s = CFStringCreateWithCString(0, value, kCFStringEncodingUTF8);
    if (s) {
        CFDictionarySetValue(env, CFSTR("DYLD_INSERT_LIBRARIES"), s);
        CFRelease(s);
    }
}

int main(int argc, char **argv) {
    if (argc != 4 || (strcmp(argv[1], "add") != 0 && strcmp(argv[1], "remove") != 0)) {
        err("usage: skeuse_vibe_plist add|remove PLIST DYLIB\n");
        return 2;
    }
    int add = strcmp(argv[1], "add") == 0;
    const char *plist = argv[2], *dylib = argv[3];

    int fd = open(plist, O_RDONLY);
    if (fd < 0) { err("skeuse_vibe_plist: cannot open plist\n"); return 1; }
    struct stat st;
    if (stat(plist, &st) != 0) { st.st_mode = 0644; }
    size_t cap = (st.st_size > 0 && st.st_size < 4 * 1024 * 1024) ? (size_t)st.st_size + 64 : 65536;
    for (;;) {
        char *buf = (char *)malloc(cap);
        if (!buf) { close(fd); err("skeuse_vibe_plist: out of memory\n"); return 1; }
        size_t len = 0;
        while (len < cap) {
            ssize_t r = read(fd, buf + len, cap - len);
            if (r < 0) { free(buf); close(fd); err("skeuse_vibe_plist: read failed\n"); return 1; }
            if (r == 0) break;
            len += (size_t)r;
        }
        if (len < cap) { close(fd);
            CFDataRef data = CFDataCreate(0, (const UInt8 *)buf, (CFIndex)len);
            free(buf);
            if (!data) { err("skeuse_vibe_plist: CFDataCreate failed\n"); return 1; }
            CFPropertyListRef pl = CFPropertyListCreateWithData(0, data, kCFPropertyListMutableContainersAndLeaves, 0, 0);
            CFRelease(data);
            if (!pl || CFGetTypeID(pl) != CFDictionaryGetTypeID()) { err("skeuse_vibe_plist: not a plist dictionary\n"); return 1; }
            CFMutableDictionaryRef dict = (CFMutableDictionaryRef)pl;
            CFMutableDictionaryRef env = (CFMutableDictionaryRef)CFDictionaryGetValue(dict, CFSTR("EnvironmentVariables"));
            if (!env || CFGetTypeID(env) != CFDictionaryGetTypeID()) {
                env = CFDictionaryCreateMutable(0, 0, &kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks);
                if (!env) { err("skeuse_vibe_plist: no EnvironmentVariables\n"); return 1; }
                CFDictionarySetValue(dict, CFSTR("EnvironmentVariables"), env);
                CFRelease(env);
            }
            char *cur = path_list_get(env);
            char *next = 0;
            if (add) {
                if (cur && in_list(cur, dylib)) { free(cur); CFRelease(pl); return 0; }
                size_t need = (cur ? strlen(cur) : 0) + strlen(dylib) + 2;
                next = (char *)malloc(need);
                if (!next) { err("skeuse_vibe_plist: out of memory\n"); return 1; }
                if (cur && *cur) { strcpy(next, cur); strcat(next, ":"); strcat(next, dylib); }
                else strcpy(next, dylib);
            } else {
                if (!cur || !in_list(cur, dylib)) { free(cur); CFRelease(pl); return 0; }
                size_t ilen = strlen(dylib);
                next = (char *)malloc(strlen(cur) + 1);
                if (!next) { err("skeuse_vibe_plist: out of memory\n"); return 1; }
                char *o = next;
                const char *p = cur;
                while (p && *p) {
                    const char *e = strchr(p, ':');
                    size_t n = e ? (size_t)(e - p) : strlen(p);
                    if (!(n == ilen && strncmp(p, dylib, n) == 0)) {
                        if (o != next) *o++ = ':';
                        memcpy(o, p, n); o += n;
                    }
                    p = e ? e + 1 : 0;
                }
                *o = 0;
            }
            set_list(env, next);
            free(next); free(cur);

            CFDataRef out = CFPropertyListCreateData(0, pl, kCFPropertyListBinaryFormat_v1_0, 0, 0);
            CFRelease(pl);
            if (!out) { err("skeuse_vibe_plist: could not serialise plist\n"); return 1; }
            char tmp[1024];
            if (strlen(plist) + 16 >= sizeof(tmp)) { err("skeuse_vibe_plist: path too long\n"); return 1; }
            strcpy(tmp, plist); strcat(tmp, ".skeuse-tmp");
            unlink(tmp);
            int wf = open(tmp, O_WRONLY | O_CREAT | O_TRUNC, st.st_mode & 0777);
            if (wf < 0) { err("skeuse_vibe_plist: cannot write temp plist\n"); return 1; }
            const UInt8 *bytes = CFDataGetBytePtr(out);
            CFIndex blen = CFDataGetLength(out);
            CFIndex done = 0;
            while (done < blen) {
                ssize_t w = write(wf, bytes + done, (size_t)(blen - done));
                if (w <= 0) { close(wf); unlink(tmp); err("skeuse_vibe_plist: write failed\n"); return 1; }
                done += w;
            }
            close(wf);
            CFRelease(out);
            chmod(tmp, st.st_mode & 0777);
            if (rename(tmp, plist) != 0) { unlink(tmp); err("skeuse_vibe_plist: rename failed\n"); return 1; }
            return 0;
        }
        free(buf);
        cap *= 2;
        if (lseek(fd, 0, SEEK_SET) != 0) { close(fd); err("skeuse_vibe_plist: file too large\n"); return 1; }
    }
}
