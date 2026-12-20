/*
 * mmiosample: black-box read-back sampler for a Broadcom D11 core behind a PCIe BAR0, through /dev/mem.
 * Reads only: no write to the BAR, the configuration space or RAM. Built static for ARM (DD-WRT, OpenWrt).
 *
 *   mmiosample BAR0 SECONDS watch OFF[,OFF...]   changes of 16-bit registers in a tight loop:
 *                                                 "t_ns tsf off old new" per change
 *   mmiosample BAR0 PASSES  matrix                full passes over 0x400-0x7fe and 0x800-0x9fe:
 *                                                 "pass t_ns tsf off value" for every word of every pass
 *   mmiosample BAR0 SECONDS rxhdr FIFO            RX DMA64 FIFO (0..5): when its current descriptor moves,
 *                                                 the first 32 bytes (RX header words 0-15) of the buffer of
 *                                                 each descriptor it passed: "t_ns tsf desc addr w0 .. w15"
 *
 * BAR0 is the physical address (sysfs resource0's start); the program maps 16 KiB of it. The time base is
 * CLOCK_MONOTONIC (t_ns) and the chip's TSF low word (MMIO 0x180, read with each sample).
 * PCICFG, if set, is the device's sysfs config file: the BAR0 window (config 0x80) is read at the start, every
 * 65536 loops and at the end, and a sample taken while it is not WIN (default 0x18001000, the D11 core) is
 * marked with '!'.
 *
 * Refused, whatever the arguments: MMIO 0x7ca (SPR 0x1e5, the key data port) and every offset outside
 * 0x180-0x186, 0x400-0x9fe and 0xa00-0xbfe; the SHM and object ports (0x160-0x16e) are outside them. In rxhdr
 * mode only the RX header is printed, never the frame's addresses: 32 bytes stop short of the MPDU's address 1
 * (the corerev 40+ header is 28 bytes, then up to 2 bytes of pad and the frame control and duration).
 */
#define _GNU_SOURCE
#include <errno.h>
#include <fcntl.h>
#include <setjmp.h>
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <time.h>
#include <unistd.h>

#define BAR_MAP		0x4000
#define TSF_LO		0x180
#define KEY_DATA	0x7ca
#define MAX_WATCH	64

static volatile uint8_t *bar;
static int memfd, cfgfd = -1;
static uint32_t win_want = 0x18001000;
static unsigned long loops;
static sigjmp_buf jb;

static void on_bus(int sig) { (void)sig; siglongjmp(jb, 1); }

static int allowed(unsigned off)
{
	if (off & 1 || off == KEY_DATA)
		return 0;
	return (off >= 0x180 && off <= 0x186) || (off >= 0x400 && off <= 0x9fe) ||
	       (off >= 0xa00 && off <= 0xbfe);
}

static uint16_t rd16(unsigned off)
{
	if (!allowed(off)) {
		fprintf(stderr, "refused offset %#x\n", off);
		exit(2);
	}
	return *(volatile uint16_t *)(bar + off);
}

static uint64_t now_ns(void)
{
	struct timespec ts;

	clock_gettime(CLOCK_MONOTONIC, &ts);
	return (uint64_t)ts.tv_sec * 1000000000u + ts.tv_nsec;
}

static uint16_t tsf(void) { return rd16(TSF_LO); }

/* The BAR0 window: 1 if it is the D11 core (or not checked), 0 if not */
static int window_ok(void)
{
	uint32_t w;

	if (cfgfd < 0)
		return 1;
	if (pread(cfgfd, &w, 4, 0x80) != 4)
		return 0;
	return w == win_want;
}

/* The DMA64 RX registers of FIFO f (d11.h's dma64regs, receive half): control, ptr, addrlow, addrhigh,
 * status0, status1 at 0x220 + 0x40 f. They are below 0x400 and outside allowed(): read through a separate,
 * fixed list. */
static uint32_t rd_dma(unsigned off)
{
	if (off < 0x200 || off >= 0x400 || (off & 3)) {
		fprintf(stderr, "refused DMA offset %#x\n", off);
		exit(2);
	}
	return *(volatile uint32_t *)(bar + off);
}

static volatile uint8_t *ram_page(uint32_t phys)
{
	static uint32_t cached = 1;
	static volatile uint8_t *map;
	uint32_t page = phys & ~0xfffu;

	if (page != cached) {
		if (map)
			munmap((void *)map, 0x1000);
		map = mmap(NULL, 0x1000, PROT_READ, MAP_SHARED, memfd, page);
		if (map == MAP_FAILED) {
			map = NULL;
			cached = 1;
			return NULL;
		}
		cached = page;
	}
	return map ? map + (phys & 0xfff) : NULL;
}

static int watch(int secs, char *list)
{
	unsigned offs[MAX_WATCH], n = 0, i;
	uint16_t last[MAX_WATCH];
	uint64_t end;
	int win = window_ok();
	char *tok;

	for (tok = strtok(list, ","); tok && n < MAX_WATCH; tok = strtok(NULL, ","))
		offs[n++] = strtoul(tok, NULL, 0);
	for (i = 0; i < n; i++)
		if (!allowed(offs[i])) {
			fprintf(stderr, "refused offset %#x\n", offs[i]);
			return 2;
		}
	printf("# watch %u offsets, window %s\n", n, win ? "ok" : "NOT the D11");
	for (i = 0; i < n; i++) {
		last[i] = rd16(offs[i]);
		printf("%llu %04x %03x - %04x\n", (unsigned long long)now_ns(), tsf(), offs[i], last[i]);
	}
	end = now_ns() + (uint64_t)secs * 1000000000u;
	while (1) {
		for (i = 0; i < n; i++) {
			uint16_t v = rd16(offs[i]);

			if (v != last[i]) {
				printf("%llu %04x %03x %04x %04x%s\n", (unsigned long long)now_ns(), tsf(),
				       offs[i], last[i], v, win ? "" : " !");
				last[i] = v;
			}
		}
		if (!(++loops & 0xffff)) {
			win = window_ok();
			if (now_ns() > end)
				break;
		}
	}
	printf("# loops %lu, window %s at the end\n", loops, window_ok() ? "ok" : "NOT the D11");
	return 0;
}

static int matrix(int passes)
{
	int p;
	unsigned off;

	printf("# matrix %d passes, window %s\n", passes, window_ok() ? "ok" : "NOT the D11");
	for (p = 0; p < passes; p++) {
		int win = window_ok();

		for (off = 0x400; off <= 0x9fe; off += 2) {
			if (off == KEY_DATA)
				continue;
			printf("%d %llu %04x %03x %04x%s\n", p, (unsigned long long)now_ns(), tsf(), off,
			       rd16(off), win ? "" : " !");
		}
	}
	return 0;
}

static int rxhdr(int secs, unsigned fifo)
{
	unsigned base = 0x220 + 0x40 * fifo;
	uint32_t ring = rd_dma(base + 0x8), cur, prev;
	uint64_t end = now_ns() + (uint64_t)secs * 1000000000u;
	unsigned long seen = 0;

	if (fifo > 5)
		return 2;
	prev = rd_dma(base + 0x10) & 0x1fff;
	printf("# rxhdr fifo %u ring %08x addrhigh %08x ctl %08x cur %04x\n", fifo, ring, rd_dma(base + 0xc),
	       rd_dma(base), prev);
	while (now_ns() < end) {
		cur = rd_dma(base + 0x10) & 0x1fff;
		while (prev != cur) {
			volatile uint8_t *d = ram_page(ring + prev), *b;
			uint32_t addr;
			int i;

			if (!d)
				break;
			addr = *(volatile uint32_t *)(d + 8);
			b = ram_page(addr);
			printf("%llu %04x %04x %08x", (unsigned long long)now_ns(), tsf(), prev, addr);
			for (i = 0; b && i < 32 && ((addr & 0xfff) + i) < 0x1000; i += 2)
				printf(" %04x", *(volatile uint16_t *)(b + i));
			printf("\n");
			prev = (prev + 16) & 0x1fff;
			seen++;
		}
	}
	printf("# descriptors %lu\n", seen);
	return 0;
}

int main(int argc, char **argv)
{
	unsigned long phys;
	int arg, rc;
	const char *cfg = getenv("PCICFG"), *w = getenv("WIN");

	if (argc < 4) {
		fprintf(stderr, "usage: %s BAR0 SECONDS|PASSES watch OFF,... | matrix | rxhdr FIFO\n", argv[0]);
		return 1;
	}
	phys = strtoul(argv[1], NULL, 0);
	arg = atoi(argv[2]);
	if (w)
		win_want = strtoul(w, NULL, 0);
	memfd = open("/dev/mem", O_RDONLY | O_SYNC);
	if (memfd < 0) {
		perror("/dev/mem");
		return 1;
	}
	if (cfg) {
		cfgfd = open(cfg, O_RDONLY);
		if (cfgfd < 0)
			perror(cfg);
	}
	bar = mmap(NULL, BAR_MAP, PROT_READ, MAP_SHARED, memfd, phys);
	if (bar == MAP_FAILED) {
		perror("mmap BAR0");
		return 1;
	}
	signal(SIGBUS, on_bus);
	if (sigsetjmp(jb, 1)) {
		printf("# SIGBUS: an access faulted, stopped\n");
		fflush(stdout);
		return 3;
	}
	setvbuf(stdout, NULL, _IOFBF, 1 << 16);
	if (!strcmp(argv[3], "watch") && argc > 4)
		rc = watch(arg, argv[4]);
	else if (!strcmp(argv[3], "matrix"))
		rc = matrix(arg);
	else if (!strcmp(argv[3], "rxhdr") && argc > 4)
		rc = rxhdr(arg, strtoul(argv[4], NULL, 0));
	else
		rc = 1;
	fflush(stdout);
	return rc;
}
