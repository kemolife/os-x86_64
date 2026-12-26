# os-x86_64

A 64-bit x86_64 operating system kernel written from scratch in Rust (`#![no_std]`, `#![no_main]`) and booted by **Limine**. The project follows a learning curriculum where each kernel subsystem is designed around formal invariants, failure modes, and observable verification in QEMU.

## Build and Run

Everything needed to cross-compile the kernel, build a bootable ISO, and launch QEMU is packaged in the `Dockerfile`. No `--platform` flag is needed because the kernel is cross-compiled with Rust `build-std` and emulated by `qemu-system-x86_64`.

Build the Docker image:

```bash
docker build -t os-x86 .
```

Build the kernel, generate `os.iso`, and boot it in QEMU:

```bash
docker run --rm -it -v "$PWD":/os os-x86
```

Press **Ctrl-C** to quit QEMU. (`scripts/run.sh` runs QEMU with plain `-serial stdio -display none -no-reboot`, without a multiplexed console, so `Ctrl-A X` does not exit.)

### Debug and GDB options

Pass `DEBUG=1` and/or `GDB=1` as environment variables to the container:

```bash
# Log CPU exceptions and resets to qemu.log (keeps serial output clean)
docker run --rm -it -e DEBUG=1 -v "$PWD":/os os-x86

# Freeze QEMU at power-on and wait for remote gdb on port 1234
docker run --rm -it -e GDB=1 -p 1234:1234 -v "$PWD":/os os-x86
```

Both flags can be combined:

```bash
docker run --rm -it -e DEBUG=1 -e GDB=1 -p 1234:1234 -v "$PWD":/os os-x86
```

## Expected Boot Output

On a normal boot, the kernel prints the following lines to serial output (`stdio`):

```text
GDT+TSS loaded
IDT loaded
EXCEPTION: #PF, faulting_addr=0xdeadbeef, error_code=0x0, rip=0x...
```

The `#PF` line comes from a temporary test read at `0xdead_beef` in `src/main.rs` to verify that page faults are caught instead of triggering a silent triple-fault reboot. The exact `rip` address varies with the build.

## Curriculum Status

Topics follow the roadmap in `CLAUDE.md`:

- [x] **0.** Limine handoff -> print to framebuffer/serial from 64-bit Rust
- [x] **1.** Serial + framebuffer console (formatting, `no_std` write)
- [x] **2.** GDT + TSS (64-bit descriptors, IST)
- [x] **3.** IDT + exceptions (16-byte gates, trap frame, `iretq`)
- [ ] **4.** Physical frame allocator (from Limine memmap)
- [ ] **5.** Virtual memory: 4-level paging, map/unmap/translate, page-fault handler
- [ ] **6.** Kernel heap + global allocator
- [ ] **7.** APIC + timer -> preemption
- [ ] **8.** Task model + context switch + scheduler
- [ ] **9.** Ring 3: user pages, `syscall`/`sysret`, first syscall
- [ ] **10.** IPC (message passing)
- [ ] **11.** Storage driver + filesystem
