# ============================================================================
# BOXGLOT / PARITY ORGAN UNIFIED WORKSPACE MAKEFILE
# ============================================================================
CC          := gcc
CLANG       := clang
COQC        := coqc
NODE        := node
PYTHON      := python3
XMLLINT     := xmllint

CFLAGS      := -O2 -Wall -Wextra -std=c11 -Iinclude
BPF_ARCH    := $(shell uname -m | sed 's/x86_64/x86/;s/aarch64/arm64/')
XDP_CFLAGS  := -O2 -g -target bpf -D__TARGET_ARCH_$(BPF_ARCH) -Iinclude

.PHONY: all coq c-bins xdp test-modem test-cas test-svg check clean

all: coq c-bins xdp

# 1. Machine-check all 8 theorems in Coq (0x1D chain, 1681 idempotence, L^8=I, W=36)
coq: parity_organ_proof.vo

parity_organ_proof.vo: parity_organ_proof.v
	$(COQC) parity_organ_proof.v
	@echo "[OK] Coq proofs verified: parity_organ_proof.vo"

# 2. Build portable C host twin (if present)
c-bins:
	@if [ -f parity_organ_userspace.c ]; then \
		$(CC) $(CFLAGS) parity_organ_userspace.c -o parity_organ_userspace && \
		./parity_organ_userspace --test-k16 && \
		./parity_organ_userspace --test-chiral-idempotence && \
		echo "[OK] Host C twin verified"; \
	fi

# 3. Build eBPF XDP UDP 3221 -> 1681 reflector (if present)
xdp:
	@if [ -f xdp/parity_udp_3221_xdp.c ]; then \
		$(CLANG) $(XDP_CFLAGS) -c xdp/parity_udp_3221_xdp.c -o parity_udp_3221_xdp.o && \
		echo "[OK] eBPF XDP object built: parity_udp_3221_xdp.o"; \
	fi

# 4. Verify bidirectional Base-36 (/[A-Z0-9]/g, W=36) + K16 (0x1D) modem
test-modem:
	$(NODE) modem_36.mjs
	@echo "[OK] Base-36 + K16 (0x1D) modem verified"

# 5. Verify reversible atomic CAS (A4 -> C4 -> B4 -> C4 -> A4 + idempotent lock)
test-cas:
	@chmod +x polyglot_iso_apex.sh cas_patch.sh
	@./polyglot_iso_apex.sh A 4 4 > /tmp/make_orig_A4.dot
	@cat /tmp/make_orig_A4.dot \
		| ./cas_patch.sh A C 4 4 \
		| ./cas_patch.sh C B 4 4 \
		| ./cas_patch.sh B C 4 4 \
		| ./cas_patch.sh C A 4 4 \
		| ./cas_patch.sh C A 4 4 > /tmp/make_roundtrip_A4.dot
	@diff -s /tmp/make_orig_A4.dot /tmp/make_roundtrip_A4.dot
	@rm -f /tmp/make_orig_A4.dot /tmp/make_roundtrip_A4.dot
	@echo "[OK] Atomic CAS round-trip & idempotence verified"

# 6. Render Series B4 SVG and validate against local SVG 1.1 DTD if available
test-svg:
	@if command -v neato >/dev/null 2>&1; then \
		./polyglot_iso_apex.sh B 4 4 | neato -Tsvg -o /tmp/make_test_B4.svg && \
		echo "[OK] Rendered /tmp/make_test_B4.svg"; \
		if [ -f svg11.dtd ] && command -v $(XMLLINT) >/dev/null 2>&1; then \
			$(XMLLINT) --noout --dtdvalid svg11.dtd /tmp/make_test_B4.svg && \
			echo "[OK] Validated against local SVG 1.1 DTD"; \
		fi; \
	fi

# Run the entire end-to-end verification suite
check: all test-modem test-cas test-svg
	@echo "=========================================="
	@echo " ALL PARITY ORGAN / BOXGLOT CHECKS PASSED "
	@echo "=========================================="

clean:
	rm -f *.vo *.vok *.vos *.glob .*.aux parity_organ_userspace parity_udp_3221_xdp.o
